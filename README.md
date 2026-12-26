<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/icon/logo_stable_light.svg">
    <img alt="Stable" src="assets/icon/logo_stable_dark.svg" width="280" />
  </picture>
</p>

<p align="center">
  <a href="https://github.com/vurglepuddle/StableNutri/actions/workflows/stable.yml">
    <img src="https://github.com/vurglepuddle/StableNutri/actions/workflows/stable.yml/badge.svg?branch=stable" alt="Stable checks" />
  </a>
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/license-GPLv3-blue" alt="GPLv3 licence" />
  </a>
  <img src="https://img.shields.io/badge/Flutter-3.44.8-02569B?logo=flutter&logoColor=white" alt="Flutter 3.44.8" />
  <img src="https://img.shields.io/badge/platforms-iOS%20%7C%20Android-lightgrey" alt="Platforms" />
  <img src="https://img.shields.io/badge/telemetry-none-brightgreen" alt="No telemetry" />
</p>

## What Stable is

Stable is a quiet nutrition tracker for Android and iOS. Log food, water, activities and body measurements without an account. Your diary stays on your device.

Set a **calorie range**, choose a line or circle to display it, and arrange Today around the things you track. The diary keeps a record of what you logged, even on days outside your range.

Stable is built with Flutter and began as a fork of [OpenNutriTracker](https://github.com/simonoppowa/OpenNutriTracker).

> **Moving to another phone or APK?** [Save a full backup with photos](#back-up-or-move-stable) before changing installations. Stable is in active development and currently distributed outside app stores.

## Privacy

* **No telemetry.** Stable sends no analytics, usage reports or crash reports.
* **Barcode scanning stays on-device.** Stable uses [`flutter_zxing`](https://pub.dev/packages/flutter_zxing), backed by zxing-cpp. It does not depend on Google ML Kit or Play Services for scanning.
* **Encrypted database.** Stable keeps its Hive database on the device and stores the encryption key through `flutter_secure_storage`.
* **Food lookup.** Online searches can send your query or barcode and language preferences to enabled food sources. Remote product images may also load over the network. Saved foods remain available offline.
* **Private exports.** A full backup can contain body measurements, cycle history and photos from every profile. The ZIP is **unencrypted**. Manage any copies you save outside the app separately.

## Features

### Track your day

* **Food diary** with Breakfast, Lunch, Dinner and Snack.
* Configurable meal splits, including Standard, OMAD, Five-small, Mediterranean, Two-meal and custom.
* Drag foods between meals and sort entries by time or macro contribution.
* **Quick Add** accepts kcal or kJ alongside optional macros. The food detail screen previews your daily total before you log a portion.
* **Custom foods, meals and recipes**, including barcode scanning inside the recipe builder.
* **Library** with favourites, rescue meals and local corrections to scanned foods. Edit one diary entry without changing the saved food.
* **Activities** from a categorised MET catalogue or custom calorie templates.
* **Water tracking** with exact volume adjustments.
* Optional **fasting timer**, with no streaks or targets.
* **Android widget** for quick logging from the home screen.
* Optional read-only **Health Connect** step imports on Android. Steps do not add calories to your budget.

### Scan food

Scan EAN and UPC barcodes, GS1 DataMatrix and supported GS1 Digital Link QR codes, or enter a barcode manually.

If a barcode is unknown, you can either create a new food for it or connect it to an item you already have. The association is saved locally for next time.

### See what is happening

* **Today** shows your calorie range, macros, water, fasting and meals. Swipe between diary days.
* **Trends** charts weight, measurements, water and intake. The food streak counts consecutive days with at least one food entry, including imported history. Yesterday’s run stays visible until you log today or the diary day ends. Calorie targets and chart filters have no effect on it.
* **Diary** lets you browse previous days and correct entries.
* **Cycle** is optional. Turn on **Track cycles** under **You → Settings → Display**. Use **Stop today** or **Choose last day** on the Cycle tab. With reminders enabled, Stable asks about the end on the last day of your usual duration. A No answer extends the estimate by one day. An unanswered estimate ends without adding confirmed days.
* **Micronutrients** for day and week views, with configurable goals and visibility.
* **Weight and body measurements** with optional target lines and calorie tapering.
* **Sources & References** for the calculations used by the app.

Tracked micronutrients currently include fibre, sodium, saturated fat, sugar, calcium, iron, potassium, vitamin D, vitamin B12 and magnesium.

### Make it yours

* Multiple local profiles with separate goals and history.
* Shared custom meal and recipe libraries between profiles.
* Light and dark themes.
* Material You on Android 12+.
* Sixteen accent presets plus custom hex colours.
* kcal or kJ.
* Metric or imperial units.
* Configurable start of the diary day, down to the minute.
* **You → Settings → Display → Arrange Today** to reorder sections by dragging or using the arrows.
* Optional daily reminder.

Stable is available in English, Czech, German, Italian, Polish, Russian, Slovak, Turkish, Ukrainian and Simplified Chinese.

## Back up or move Stable

1. In the current installation, open **You → Settings → Data → Export / Import App Data → Full backup**.
2. Choose **Save full backup**. Keep `stable-full-backup.zip` somewhere private outside the app. Check for a missing-photo warning.
3. On the destination, open **Full backup → Restore full backup**, select the ZIP and review the confirmation. Restore replaces the visible data on the destination. Close and reopen Stable when prompted.
4. Check each profile, an older diary day, Library items and photos before removing the old installation. Re-enable reminders and automatic step imports if desired.

The full ZIP contains every profile, settings, goals, diary entries, weight and measurements, shared Library, water, fasting, step and Cycle history, and local profile, food and recipe photos. It also includes photos attached only to diary entries. Remote product images stay as links.

**Changing Android signing keys?** Keep the original app installed while you verify a restore in a separate installation. See the [Android transfer guide](docs/export-format.md#moving-between-android-builds) for the difference between an update and a migration.

### Other ways to import and share

* Choose [legacy JSON or CSV](docs/export-format.md#legacy-selective-json--csv) for selective transfers or spreadsheets. CSV omits photos.
* Paste JSON for ad-hoc meal imports.
* Share individual meals, recipes and activities as QR codes.
* Import a Lifesum export archive.

The Lifesum importer shows a preview before writing anything, preserves days already tracked in Stable, and journals the import so it can be rolled back. Lifesum does not export actual water events, so estimated water data is clearly marked as estimated.

## Food data

| Source                                              | Notes                                                                                                                                                                        |
| --------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [Open Food Facts](https://world.openfoodfacts.org/) | Text search and barcode lookup. Works without configuration.                                                                                                                 |
| Supabase reference backend                          | Multi-source backend for [USDA FoodData Central](https://fdc.nal.usda.gov/) and [Bundeslebensmittelschlüssel](https://www.blsdb.de) 4.0. Requires your own Supabase project. |
| USDA FoodData Central direct                        | Requires `FDC_API_KEY`. Not currently exposed in the UI.                                                                                                                     |

You can choose which sources Stable searches under **You → Settings → Data → Food databases**.

No shared backend credentials are included in this repository. Open Food Facts and barcode scanning work out of the box. Supabase-backed sources remain disabled until you configure your own project.

The reference backend is based on [OpenNutriTracker-Backend](https://github.com/simonoppowa/OpenNutriTracker-Backend). Setup instructions are in [`docs/supabase-self-hosting.md`](docs/supabase-self-hosting.md).

## Building from source

Use the default `stable` branch and **Flutter 3.44.8**, pinned in [`.fvmrc`](.fvmrc). For a fresh Android checkout, run the following commands.

```sh
git clone https://github.com/vurglepuddle/StableNutri.git
cd StableNutri

cp .env.example .env
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
flutter run --flavor develop
```

`.env.example` provides placeholders for code generation. Configure only the services you use.

```text
FDC_API_KEY
SUPABASE_PROJECT_URL
SUPABASE_PROJECT_ANON_KEY
```

After changing `.env`, regenerate the ignored `env.g.dart` file.

```sh
dart run build_runner build
```

For an optimised Android build, run `just apk` or `flutter build apk --release --flavor develop`. The APK is written to `build/app/outputs/flutter-apk/app-develop-release.apk`. Without `android/key.properties`, this build uses the local Android debug key. Back up your data before changing machines or keys.

## Checks and contributions

[Stable checks](https://github.com/vurglepuddle/StableNutri/actions/workflows/stable.yml) runs on GitHub for working branches, pushes to `stable` and pull requests targeting `stable`. It checks generated code, translations, formatting, static analysis, unit and widget tests, and an Android debug build with placeholder credentials.

See [Windows and Android setup](GettingStarted.md), [contributing and translations](CONTRIBUTING.md) and the [architecture notes](CLAUDE.md). Issues and pull requests are welcome.

## Disclaimer

Stable is not a medical application. The data it provides is not medically validated and should be used with caution.

Maintain a healthy lifestyle and consult a qualified professional if you have health concerns. Use during illness, pregnancy or lactation is not recommended.

Stable is still in active development. Bugs, errors and crashes may occur.

## Acknowledgments

Stable began as a fork of [OpenNutriTracker](https://github.com/simonoppowa/OpenNutriTracker) by Simon Oppowa. Great foundation, and a lot of Stable still owes its existence to that work.

Food data is provided by or derived from:

* [Open Food Facts](https://world.openfoodfacts.org/)
* [USDA FoodData Central](https://fdc.nal.usda.gov/) (CC0)
* [Bundeslebensmittelschlüssel](https://www.blsdb.de) 4.0 (CC BY 4.0, © Max Rubner-Institut)

[Anuvaad INDB](https://anuvaad.org.in) (CC BY 4.0) and [TBCA Brazil](https://www.tbca.net.br) (USP/FoRC) are prepared as future sources.

Dietary Reference Intake values come from the U.S. National Academies' Institute of Medicine tables.

Barcode decoding uses [zxing-cpp](https://github.com/zxing-cpp/zxing-cpp) through [`flutter_zxing`](https://pub.dev/packages/flutter_zxing).

## License

Stable is licensed under the GNU General Public License v3.0, inherited from OpenNutriTracker.

See [LICENSE](LICENSE).
