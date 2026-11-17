# Patient App — Flutter

GetX + feature-based clean architecture. Bangla-first UI (Hind Siliguri font).

```
lib/
  core/        config, theme, network (Dio + auto token refresh), routes, services (secure storage, session), utils (Bangla numbers/dates, Asia/Dhaka)
  data/        models + repositories (the only layer that knows API paths)
  features/    auth · home · locations · specialties · doctors · appointments (booking flow + my bookings) · profile
  shared/      reusable widgets (doctor card, avatar, shimmer skeletons, empty/error states, emergency banner)
```

## Run
```bash
flutter pub get
flutter run                                              # Android emulator → http://10.0.2.2:4000/api/v1
flutter run --dart-define=API_URL=http://192.168.0.10:4000/api/v1   # real phone on the same Wi-Fi
flutter build apk --release --dart-define=API_URL=https://api.example.com/api/v1
```

Demo login: any `01XXXXXXXXX` number, OTP `123456` (backend in `OTP_DEV_MODE`).

## Notes
- Tokens are stored with `flutter_secure_storage` (Keychain / Keystore), never in plain prefs.
- Demo doctors always show a “নমুনা” badge.
- Payment button is disabled until the bKash phase; bookings are reserved (PENDING_PAYMENT) and released automatically if unpaid.
- `google_fonts` is pinned to 8.x: 9.x depends on the separate `material_ui` package and is incompatible with Flutter’s built-in Material types.
