# Smiley Toothy · Android 1.0.0 (1)

This checklist covers the Android build with AdMob. The Android ID is
`com.chamuditha.smileytoothy`. Check its availability and spelling before the first upload.
The old development package has separate app storage.

## Local build

Keep a secure backup of `android/upload-keystore.jks` and `android/key.properties`.
Both are ignored by Git. Restore the same files on a new build computer.
The store path in the properties file is relative to the Android project directory.
Never publish either file or the contents of a local environment file.

```powershell
flutter pub get
flutter analyze lib test
flutter test
flutter build appbundle --release --dart-define-from-file=.env.admob.json
keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab
```

Check for the Smiley Toothy upload certificate. Record the upload certificate fingerprint
privately and match it before every release. Increase the build number in pubspec.yaml
for each new Play upload. Use Play App Signing.

## Listing draft

**Smiley Toothy**

Build a brushing habit with timers, reminders and a playful tooth friend.

Pick your morning and evening brushing times. Follow a timer with optional voice
guidance, see your completed routines on the calendar and track your daily streak.
Finish challenges to collect coins, choose accessories and decorate your virtual
tooth’s room. Play, feed and wash Toothy between routines.

Use English, Sinhala or Tamil. Your profile and progress are stored on this
device. Clearing app storage permanently removes your progress.

## Before submitting

- Confirm the developer account type with Play Support. Describe the actual brushing
  guidance, reminders and tracking when completing the health declaration.
- Review the support email and retention practices in `docs/privacy.html`. Host that
  file alone at a public HTTPS URL. Check it without signing in and enter the URL in Play Console.
- Complete Data safety, target audience, Families, app access, ads, content rating and
  health declarations for the actual bundle. Supply an icon, feature graphic and screenshots.
- Use an internal test install on a real Android device. Check cold launch offline,
  registration, editing, all three languages, timer completion, permissions denied and granted,
  reminders after reboot, optional overlay, launcher icon changes and notification taps.
  Test deletion only with disposable profiles. Reopen and check that records and alarms are gone.
- Review the in-app notice and privacy page against the actual AdMob configuration.
  Check the app ID, consent, child-directed treatment, SDK eligibility and placements.
  Only include `--dart-define-from-file=.env.admob-family.json` for family full-screen
  ads after verifying dismissal controls and age restrictions. Never commit live IDs.
- Complete the testing requirements shown for your developer account before production.
