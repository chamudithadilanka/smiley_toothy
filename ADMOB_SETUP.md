# Smiley Toothy on Android

## Test the placements

Run `flutter run` on an Android emulator. Register with a test profile, then open the sidebar on Home and select Brush History. Debug and profile builds use Google's sample app ID and sample banner, interstitial and rewarded units. Test impressions earn no revenue. Never click a live ad to test it.

- Use test profiles aged 8, 12, 13, 17 and 18. The first four must receive child treatment and must never be asked to consent to personalized ads. The adult flow can show a privacy form when configured and required. Use Google's [UMP testing instructions](https://developers.google.com/admob/flutter/privacy) to verify regional consent behavior on test devices.
- Under 18 is this app's conservative boundary. Every placement requests G-rated, non-personalized ads. The existing registration age field has no default. Missing or invalid ages, a failed consent refresh, or a negative `canRequestAds` result suppress all ads.
- Check Brush History and Daily Streak for banners at every valid age. In the shop, fridge, toothpaste cabinet and bed sheet wardrobe, profiles under 18 should see no banner when a full-screen unit is configured for that menu. If no eligible full-screen unit is configured, check the banner instead. Adults keep the existing banners. Profiles under 13 must never have a rewarded video offer. Verify that purchases, equipment changes and reward claims work without an ad.
- Open the fridge, the unlocked toothpaste cabinet and the bed sheet wardrobe. When a banner is eligible, each selection menu has one separate banner area. After a recorded impression, reopening that menu within one minute skips the banner. Closing the menu returns to ad-free gameplay.
- Check offline use, rotation, returning from history and changing profiles. A 320×50 banner needs at least 320 logical pixels of width and 480 of screen height (680 for selection menus). A compact menu can still show an eligible interstitial. Keep gameplay, timers and app launch ad-free.
- With a test profile aged 13 or older, preview a locked accessory. When the optional rewarded ad is ready, tap the video button to earn 10 Tooth Coins. Verify early dismissal earns nothing, completion updates the balance once, and buying immediately after a reward shows no interstitial. Check that themes and owned accessories have no video offer.
- For Android test profiles aged 8, 12, 13, 17 and 18, look for the localized “An ad may follow” notice. Check successful claim, unlock, equip and theme actions in Tooth Shop. In the room, choose a different toothpaste, apply a different bed sheet or buy food and press the table button. Cancelling, dragging and opening a preview must never show a full-screen ad.
- Only a preloaded interstitial can show. The first eligible completion may show one. The next requires both two minutes and at least one skipped completion across all menus in this app session. Test failed purchases, closing the menu early and offline use. Shopping, rewards and selections must work without viewing an ad.
- Review [AdMob interstitial placement rules](https://support.google.com/admob/answer/6201362?hl=en) before launch. Confirm that unknown ages have no ads. Check that an adult ad already in memory cannot play after switching to a child profile.
- After dismissing an interstitial, leave the shop open and make another selection during the two-minute break. A replacement can load during the break but must stay hidden until another eligible selection. Reopening a picker starts a fresh load after consent.
- Run `flutter test test/tooth_rewards_test.dart test/family_banner_test.dart test/selection_interstitial_test.dart` for audience, build IDs, repeated display, failed loads and disposal checks.

## If test ads stop loading on the Windows emulator

Normal Android debug runs (`flutter run` or `flutter build apk --debug`) select the [Google Mobile Ads Next-Gen SDK](https://developers.google.com/admob/flutter/android-next) in the ads plugin's Gradle project. This was verified on Pixel_9a where the legacy SDK returned repeated no-fill responses for interstitial samples. Use a full rebuild after changing SDKs. Hot reload cannot change the native Android dependency. Profile and release builds retain their default SDK. Verify the signed build separately before launch.

If Logcat reports unresolved hosts, check whether the emulator can resolve `www.google.com` and `googleads.g.doubleclick.net`. A loaded banner or a previously cached full-screen ad can remain visible during a DNS outage.

Run `.\tool\start-emulator.ps1 -CheckOnly` in PowerShell to test the current Windows DNS server without starting a device. When Pixel_9a is stopped, run `.\tool\start-emulator.ps1` to start it with that DNS server. This uses Android's [emulator DNS launch option](https://developer.android.com/studio/run/emulator-troubleshooting) for that run only. The script does not stop a running device, wipe user data or change Windows DNS. Run `flutter run` in another terminal after boot.

In a debug build, filter Logcat for `[AdMob]` to distinguish load failures, timeout, readiness, display and skipped selections. A network retry never launches a full-screen ad on its own.

If you see `No fill (3)`, Google received the request but returned no ad. Banners and interstitials have separate responses. The Android debug build tries the [Google Ad Manager interstitial sample](https://developers.google.com/ad-manager/mobile-ads-sdk/flutter/interstitial) once if the [AdMob sample](https://developers.google.com/admob/flutter/interstitial) returns no fill. If both fail, the open menu retries the primary unit after 30 seconds, then 60 seconds, then every 120 seconds. A successful load resets this backoff. Release builds never use the demo fallback.

To verify display, wait for `interstitial ready` in the log, then equip a different unlocked accessory with an adult test profile. Look for `interstitial displayed`, dismiss the test ad and check that a replacement loads. If both sample units consistently return no fill, collect the SDK version, device model, test unit ID and time of the requests for the [Google Mobile Ads SDK forum](https://groups.google.com/g/google-admob-ads-sdk).

## Before enabling live ads

1. Choose your final Android application ID and configure a private upload key. The current example package and debug signing configuration are for development.
2. In AdMob, create the Android app and separate banner, interstitial and [rewarded](https://developers.google.com/admob/flutter/rewarded) ad units. Set the rewarded amount to 10 Tooth Coins to match the shop offer. Configure and publish the applicable Privacy & messaging forms. Check [AdMob Families guidance](https://support.google.com/admob/answer/6223431?hl=en) and [certified SDK versions](https://support.google.com/googleplay/android-developer/answer/12955712?hl=en) before each release. Review every ad source if you add mediation.
3. Publish a privacy policy covering local profiles, age handling, consent and the [Google Mobile Ads SDK's data practices](https://developers.google.com/admob/android/privacy/play-data-disclosure). Review local profile fields for data minimization. Removing the advertising ID permission does not disable all SDK data collection.
4. In Play Console, accurately declare the intended age groups, ads, Data safety, content rating and applicable health features. Review [Families requirements](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en) and test the actual signed build with test devices before launch.

## Build with your own IDs

In PowerShell, replace the applicable placeholders with IDs from the same AdMob account. The app ID contains a tilde and the unit ID contains a slash.

```powershell
flutter build appbundle --release `
  --dart-define=ADMOB_ANDROID_APP_ID=ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY `
  --dart-define=ADMOB_ANDROID_BANNER_ID=ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ `
  --dart-define=ADMOB_ANDROID_INTERSTITIAL_ID=ca-app-pub-XXXXXXXXXXXXXXXX/IIIIIIIIII `
  --dart-define=ADMOB_ANDROID_REWARDED_ID=ca-app-pub-XXXXXXXXXXXXXXXX/RRRRRRRRRR `
  --dart-define=ADMOB_ANDROID_FAMILY_INTERSTITIAL_ID=ca-app-pub-XXXXXXXXXXXXXXXX/FFFFFFFFFF `
  --dart-define=ADMOB_ANDROID_FAMILY_REWARDED_ID=ca-app-pub-XXXXXXXXXXXXXXXX/CCCCCCCCCC
```

Missing, malformed, mismatched or Google demo IDs disable banner requests in release builds. The banner ID and app ID are required for ads. You can omit the interstitial or rewarded ID to disable that format independently. The rewarded ID must be distinct from both other ad units. Valid IDs do not guarantee ad delivery or Play approval. Do not put passwords, API keys or signing credentials in Dart defines.

## Full-screen ads for children and teens

Android uses `ADMOB_ANDROID_FAMILY_INTERSTITIAL_ID` for ages 1–17. Only ages 13–17 can use `ADMOB_ANDROID_FAMILY_REWARDED_ID`. For children under 13, use a separate family interstitial ID that is different from the banner, adult and rewarded IDs. A missing or invalid family ID disables that format without falling back to adult inventory. If the menu has no eligible full-screen unit, it can show a banner instead.

Before serving live family interstitials, turn off [High-engagement ads](https://support.google.com/admob/answer/15525707?hl=en-GB) in AdMob under Apps → Smiley Toothy → App settings. For standard units this limits the interstitial skip time to five seconds. Verify the actual dismissal controls for each source. This setting does not control partner bidding units or guarantee a five-second exit for rewarded ads.

Before using either family ID, verify that every source uses a [Families self-certified SDK](https://support.google.com/googleplay/android-developer/answer/12955712?hl=en) and that each full-screen ad, including an optional rewarded ad, has a clear way to exit by five seconds as required by [Google Play Families](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en). The native ad SDK controls dismissal. A test ad, child tagging and the G rating alone cannot verify how live creatives behave. Keep the reward set to 10 Tooth Coins and check both closing early and completing the offer.
