# VOIDFIT
**BUILD. TRACK. EVOLVE.** — a private, offline-first personal fitness tracker for Android (Flutter).

## Develop
```bash
flutter pub get
dart run build_runner build      # regenerate Drift code after editing tables
flutter analyze && flutter test
flutter build apk --debug
```
See `docs/DEVELOPMENT_LOG.md` for architecture decisions and progress.
