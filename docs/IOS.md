# iPhone build without a Mac

The `ios/` project is generated and configured (camera/photo permission strings, display name, bundle id
`com.voidfit.voidfit`, iOS 15+). It cannot be built on Linux; use CI.

## 1. Verify it compiles
Push to GitHub. `.github/workflows/ios.yml` runs analyze, tests and an unsigned `flutter build ios` on a macOS runner.
Run it manually from the Actions tab (workflow_dispatch). Note: macOS runners are free for public repos and metered
(10x minutes) for private ones.

## 2. Run it on your iPhone
An unsigned build cannot be installed. You need an Apple Developer account:
- **Free account**: sideload with a re-signing tool (e.g. Sideloadly, AltStore) from Linux/Windows using the unsigned
  IPA artifact. The install expires every 7 days and is limited to 3 apps.
- **Paid ($99/yr)**: create an App Store Connect API key, a distribution certificate and provisioning profile, then add
  them as repository secrets and extend the workflow (or use Codemagic, which automates signing and TestFlight upload
  with the API key). TestFlight installs last 90 days.

## 3. Still to do before App Store
- App icon set (`ios/Runner/Assets.xcassets/AppIcon.appiconset`) — currently the Flutter default.
- Launch screen branding, privacy policy URL (photos are stored on-device only).
- A real-device pass: bottom sheets with the keyboard, swipe-back, camera flow.

## Web version (no Apple account needed)
`flutter build web` produces a PWA; `.github/workflows/web.yml` publishes it to GitHub Pages. On an iPhone: open the
link in Safari → Share → Add to Home Screen. Data is stored in the browser (IndexedDB) on that device only.
Limitations: progress photos are disabled on web; Safari may clear site data after ~7 days of non-use unless the app is
added to the Home Screen.
