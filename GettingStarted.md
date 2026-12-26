# Getting started

## Android development with Windows 11

This IDE setup is tested on Windows 11.

For setup first you need the following things:

- Android SDK and Android Emulator
- Flutter
- IDE like Android Studio or VS Code with Flutter Plugin installed.

Use paths for SDKs without spaces and special characters.

### Setup Android SDK and Emulator

1. Download Android Studio from https://developer.android.com/studio and install. Keep "Android Virtual Device" checked. Start Android Studio after installation.

2. Install the Android SDK when asked.

3. After finishing the SDK installation you should the "Welcome to Android Studio" Screen. Click on "More Actions" -> "SDK Manager", switch to "SDK Tools" tab and check "Android SDK Command-line Tools (latest)", click "OK" and install the tools.

4. Check under "More Actions" -> "Virtual Device Manager" if a virtual phone was set up, if not create one, e.g. a Medium Phone with Default Settings.

5. Close Android Studio.

### Set up Stable in VS Code

Install [FVM](https://fvm.app/) and the Flutter extension for VS Code.
Clone Stable and open the repository folder in VS Code. Run the following
commands in PowerShell for a fresh checkout.

```powershell
git clone https://github.com/vurglepuddle/StableNutri.git
Set-Location StableNutri
fvm install
if (!(Test-Path -LiteralPath .env)) { Copy-Item -LiteralPath .env.example -Destination .env }
fvm flutter pub get --enforce-lockfile
fvm flutter gen-l10n
fvm dart run build_runner build
```

FVM uses the version in `.fvmrc`. If needed, point VS Code at the resulting
`.fvm/flutter_sdk` directory. The environment template has placeholders for
optional food services. See [Supabase setup](docs/supabase-self-hosting.md).
Keep `.env` private and rerun code generation after changing it.

### Run the Android app

Start an emulator in Android Studio’s Device Manager. From the project folder,
check the device list and run the develop flavour.

```powershell
fvm flutter devices
fvm flutter run --flavor develop
```

Use an emulator or separate test device for development if you already have
a daily installation. Before switching APKs or signing keys, read the
[Android transfer guide](docs/export-format.md#moving-between-android-builds).
