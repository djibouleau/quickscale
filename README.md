<div align="center">

<img src="assets/icon/icon.png" width="110" alt="QuickScale logo">

# QuickScale

**An Android app for Bluetooth body scales that never signs in and never
phones home.**

Step on the scale, watch the weight settle, and the reading is saved.
No account, no cloud, no `INTERNET` permission.

[![Release APK](https://github.com/djibouleau/quickscale/actions/workflows/release-apk.yml/badge.svg)](https://github.com/djibouleau/quickscale/actions/workflows/release-apk.yml)

</div>

---

## Why this exists

The scale came with a vendor app that wants an account, a network connection
and a privacy policy to tell you a number your bathroom floor already knows.

This one stores every reading on the device, asks for nothing, and has no way
to talk to a network even if it wanted to.

## What it does

- **Live weight** while you're standing on the scale, then the locked reading.
- **History**, stored on the device with `shared_preferences`. Nothing leaves the phone.
- **kg or lb** on the hero display; readings are always stored in kg.
- **Body-fat estimates** from your height, age and sex — clearly labelled as
  estimates, because that is what they are (see below).
- A profile screen, which is the only place the app asks you for anything.

## What it does *not* do

**It does not measure body fat.** The percentages it shows are computed from
the height, age and sex you enter, using two published formulas (Deurenberg
and CUN-BAE), and the app names which formula produced which number. They are
estimates in the ordinary sense of the word: useful for watching a trend, not
for a clinical figure. Nothing in this app performs a body-composition
measurement.

## Supported hardware

Developed and used against a single OKOK International body scale. Other
units from the same family may work; nothing else has been tested. If yours
works, or doesn't, an issue saying which model you have is welcome.

## Build

Android only. Requires the Flutter SDK (built with 3.50.x).

```bash
flutter pub get
flutter build apk --split-per-abi
```

The APKs land in `build/app/outputs/flutter-apk/`. For most phones that is
`app-arm64-v8a-release.apk`. Release builds are currently signed with the debug
key — fine for sideloading onto your own phone, not for distribution.

To run on a connected device:

```bash
flutter run --release
```

Launcher icons are generated, not hand-placed:

```bash
dart run flutter_launcher_icons
```

## Signing

Release builds are signed with whatever `android/key.properties` points at. That
file is gitignored and never in the repo; when it is absent the build falls back
to debug keys, so a fresh clone still produces a working `--release` APK — just
not a distributable one.

To sign your own builds, create a keystore **outside the repository** and write
a `key.properties` naming it:

```
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

CI does the same thing from repository secrets — see
`.github/workflows/release-apk.yml`. The four secrets it looks for are
`KEYSTORE_BASE64` (the `.jks`, base64-encoded), `KEY_ALIAS`, `KEY_PASSWORD` and
`STORE_PASSWORD`. With none of them set the workflow still runs and still
produces APKs, debug-signed, so pull requests from forks aren't blocked.

Keep the keystore and its passwords backed up somewhere you trust. Lose them and
you cannot ship an update that Android will install over an existing copy.

## Permissions

| Permission | Why |
|---|---|
| `BLUETOOTH_SCAN` (`neverForLocation`) | Receive the scale's advertisements |
| `BLUETOOTH_CONNECT` | Required by the BLE plugin's availability check |
| `BLUETOOTH`, `BLUETOOTH_ADMIN`, `ACCESS_FINE_LOCATION` | Android 11 and below only (`maxSdkVersion="30"`) |

There is deliberately no `INTERNET` permission. The app cannot talk to a
network even if a future dependency wanted to.

## Layout

```
lib/
  main.dart                 app shell
  src/
    scale/                  pure-Dart protocol decoders, no BLE, no Flutter
      scale.dart            barrel
      okok_advert.dart      decoder used by the supported scale
      protocol.dart         decoder for an alternative firmware variant
      okok_app.dart         decoder for an alternative firmware variant
      body_metrics.dart     BMI, Deurenberg, CUN-BAE, curve fitting
      models.dart           ScaleMeasurement and friends
    scale_scanner.dart      the radio (universal_ble) — the only platform code
    screens/                home, measure, profile
    widgets/                fat estimates
    history.dart            persistence
    profile.dart            user profile
    theme.dart              colours, Inter, trend-pill colours
    units.dart              kg/lb formatting
test/
  scale/                    decoder and body-metrics unit tests
  *.dart                    widget and theme tests
```

`lib/src/scale/` has no dependency on Flutter or on any BLE package: hand it
bytes, get back a `ScaleMeasurement`. It began life as a separate package
driven by a desktop CLI, which is why the seam is clean.

## Credits

Inter is vendored in `assets/fonts/` under the SIL Open Font License
(see `assets/fonts/Inter-LICENSE.txt`) rather than fetched at runtime.

## Licence

MIT — see [LICENSE](LICENSE).
