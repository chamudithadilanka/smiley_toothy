# Smiley Toothy on Android

## Test the placements

Run `flutter run` on an Android emulator. Register with a test profile, then open the sidebar on Home and select Brush History. Debug and profile builds use Google's sample app ID and sample banner and interstitial units. Test impressions earn no revenue. Never click a live ad to test it.

- Use test profiles aged 8, 13, 17 and 18. The first three must receive child treatment and must never be asked to consent to personalized ads. The adult flow can show a privacy form when configured and required. Use Google's [UMP testing instructions](https://developers.google.com/admob/flutter/privacy) to verify regional consent behavior on test devices.
- Under 18 is this app's conservative boundary. Every placement requests G-rated, non-personalized ads. The existing registration age field has no default. Missing or invalid ages, a failed consent refresh, or a negative `canRequestAds` result suppress the banner.
- Check Brush History, Daily Streak and Tooth Shop. The shop keeps one fixed banner across Accessories, Themes and Rewards. Buying, equipping and claiming rewards must work without an ad.
- Open the fridge, the unlocked toothpaste cabinet and the bed sheet wardrobe. Each selection menu has one separate banner area. After a recorded impression, reopening that menu within one minute skips the banner. Closing the menu returns to ad-free gameplay.
- Check offline use, rotation, returning from history and changing profiles. A 320×50 banner needs at least 320 logical pixels of width and 480 of screen height (680 for selection menus). A compact menu can still show an eligible interstitial. There are no video rewards, game ads, timer ads or app-open ads.
- For Android profiles aged 18 and over, look for the localized “An ad may follow” notice. Check successful claim, unlock, equip and theme actions in Tooth Shop. In the room, choose a different toothpaste, apply a different bed sheet or buy food and press the table button. Cancelling, dragging and opening a preview must never show a full-screen ad.
- Only a preloaded interstitial can show. The first eligible completion may show one. The next requires both two minutes and at least one skipped completion across all menus in this app session. Test failed purchases, closing the menu early and offline use. Shopping, rewards and selections must work without viewing an ad.
- Review [AdMob interstitial placement rules](https://support.google.com/admob/answer/6201362?hl=en) before launch. Confirm all full-screen placements are absent for minors and unknown ages.
- After dismissing an interstitial, leave the shop open and make another selection during the two-minute break. A replacement can load during the break but must stay hidden until another eligible selection. Reopening a picker starts a fresh load after consent.
- Run `flutter test test/family_banner_test.dart test/selection_interstitial_test.dart` for audience, build IDs, repeated display, failed loads and disposal checks.

## If test ads stop loading on the Windows emulator

Normal Android debug runs (`flutter run` or `flutter build apk --debug`) select the [Google Mobile Ads Next-Gen SDK](https://developers.google.com/admob/flutter/android-next) in the ads plugin's Gradle project. This was verified on Pixel_9a where the legacy SDK returned repeated no-fill responses for interstitial samples. Use a full rebuild after changing SDKs. Hot reload cannot change the native Android dependency. Profile and release builds retain their default SDK. Verify the signed build separately before launch.

If Logcat reports unresolved hosts, check whether the emulator can resolve `www.google.com` and `googleads.g.doubleclick.net`. A loaded banner or a previously cached full-screen ad can remain visible during a DNS outage.

Run `.\tool\start-emulator.ps1 -CheckOnly` in PowerShell to test the current Windows DNS server without starting a device. When Pixel_9a is stopped, run `.\tool\start-emulator.ps1` to start it with that DNS server. This uses Android's [emulator DNS launch option](https://developer.android.com/studio/run/emulator-troubleshooting) for that run only. The script does not stop a running device, wipe user data or change Windows DNS. Run `flutter run` in another terminal after boot.

In a debug build, filter Logcat for `[AdMob]` to distinguish load failures, timeout, readiness, display and skipped selections. A network retry never launches a full-screen ad on its own.

If you see `No fill (3)`, Google received the request but returned no ad. Banners and interstitials have separate responses. The Android debug build tries the [Google Ad Manager interstitial sample](https://developers.google.com/ad-manager/mobile-ads-sdk/flutter/interstitial) once if the [AdMob sample](https://developers.google.com/admob/flutter/interstitial) returns no fill. If both fail, the open menu retries the primary unit after 30 seconds, then 60 seconds, then every 120 seconds. A successful load resets this backoff. Release builds never use the demo fallback.

To verify display, wait for `interstitial ready` in the log, then equip a different unlocked accessory with an adult test profile. Look for `interstitial displayed`, dismiss the test ad and check that a replacement loads. If both sample units consistently return no fill, collect the SDK version, device model, test unit ID and time of the requests for the [Google Mobile Ads SDK forum](https://groups.google.com/g/google-admob-ads-sdk).

## Before enabling live ads

1. Choose your final Android application ID and configure a private upload key. The current example package and debug signing configuration are for development.
2. In AdMob, create the Android app and separate banner and interstitial ad units. Configure and publish the applicable Privacy & messaging forms. Check [AdMob Families guidance](https://support.google.com/admob/answer/6223431?hl=en) and [certified SDK versions](https://support.google.com/googleplay/android-developer/answer/12955712?hl=en) before each release. Review every ad source if you add mediation.
3. Publish a privacy policy covering local profiles, age handling, consent and the [Google Mobile Ads SDK's data practices](https://developers.google.com/admob/android/privacy/play-data-disclosure). Review local profile fields for data minimization. Removing the advertising ID permission does not disable all SDK data collection.
4. In Play Console, accurately declare the intended age groups, ads, Data safety, content rating and applicable health features. Review [Families requirements](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en) and test the actual signed build with test devices before launch.

## Build with your own IDs

In PowerShell, replace all three placeholders with IDs from the same AdMob account. The app ID contains a tilde and the unit ID contains a slash.

```powershell
flutter build appbundle --release `
  --dart-define=ADMOB_ANDROID_APP_ID=ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY `
  --dart-define=ADMOB_ANDROID_BANNER_ID=ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ `
  --dart-define=ADMOB_ANDROID_INTERSTITIAL_ID=ca-app-pub-XXXXXXXXXXXXXXXX/IIIIIIIIII
```

Missing, malformed, mismatched or Google demo IDs disable banner requests in release builds. Leaving the interstitial ID empty keeps only banner ads. Using the banner ID for both formats disables interstitials. Valid IDs do not guarantee ad delivery or Play approval. Do not put passwords, API keys or signing credentials in Dart defines.
