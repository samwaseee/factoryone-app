# factoryone

Industrial Enterprise Management Suite

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
# Local demo account buttons

Copy `demo.env.example.json` to the ignored `demo.env.json`, set `DEMO_PASSWORD` in that local file, and run the app with:

```sh
flutter run --dart-define-from-file=demo.env.json
```

The demo account buttons appear in debug and release builds only when `DEMO_PASSWORD` is non-empty. Keep `demo.env.json` local; it is ignored by git.
