# Export and backup formats

## Full backup (version 1)

Open **You → Settings → Data → Export / Import App Data → Full backup**.
Choose **Save full backup** to create `stable-full-backup.zip`.
Save it outside the app and check any warning about missing photos.
Keep this ZIP private. It contains unencrypted data from every profile.

On the destination, choose **Restore full backup** on the same screen.
Stable validates the archive before asking you to confirm. You can cancel at
that point without changing anything. Confirm only when you want the backup
to replace the visible data. Close and reopen Stable when prompted.

### Moving between Android builds

**Updating in place.** For a normal sideloaded update, keep the application
ID and signing key the same and use an equal or higher version code. Android
retains app data during an in-place update. A normal update needs no restore.
See [Android's update requirements](https://developer.android.com/google/play/app-updates).

**Changing the signing key or application ID.** The `develop` release build
uses the local debug key if `android/key.properties` is absent. A different
machine may use a different key. An unrelated signing key cannot directly
replace the installed app under the same ID. If Android rejects the update,
keep the original installation and its data.

1. Save a fresh full backup. Keep a second private copy off the phone if
   possible. Make sure any reported missing photos are accounted for.
2. Use a second device or a destination build with a different application ID
   so the original installation remains available. Back up any existing
   destination data first. Selecting another profile in the same installation
   does **not** isolate a full restore.
3. Restore the ZIP on the destination and reopen Stable. Check every profile,
   older and recent diary entries, Library items, photos and settings. Check
   reminder and step permissions before enabling those features again.
4. Retain the original installation until the checks pass. If you continued
   logging during the trial, repeat the transfer with a fresh backup before
   switching. Full restore replaces the destination data. Changes on two
   devices cannot be merged by restoring a ZIP.

### Contents and validation

This is a separate format from the legacy selective imports below. Its manifest
is `stable_backup.json`, with `format: "stable-full-backup"`, `version: 1`,
`createdAt`, `activeProfile`, `stores`, `images` and `missingImages`.
Each store has a `base`, a profile `suffix` (empty for global stores), and `rows`
containing the original string/integer Hive `key` plus the JSON `value`.
Rows preserve nested diary snapshots and recipe ingredients. Dates use ISO 8601.

The bundle includes:

- All profiles, personal data, goals and app settings.
- Food/activity logs, tracked-day totals, weights and body measurements.
- Shared saved foods (including corrected remote products), recipes, activity
  templates and their Favorite/Rescue labels.
- Water, fasting sessions, step snapshots/consent settings, Cycle records and
  estimates, and the Lifesum import journal.
- Referenced local meal, recipe and profile images, including snapshot-only
  photos. Already-missing source photos are listed and reported to the user.

The ZIP excludes encryption keys, OS permissions, scheduled OS notifications
and disposable remote search caches. Remote product images remain URLs and
may need a network connection to display.

Import checks the format/version, complete store set, keys, profiles, records,
attachment names, checksums and sizes before staging. Compressed and expanded
content are limited to 512 MiB, with per-entry decompression bounded to its
declared size. Duplicate paths, traversal paths, symlinks, encrypted archives,
unsupported compression and incomplete/corrupt bundles are rejected.

Restore writes new encrypted boxes under a random `restore_...` namespace and
images in a separate directory. Only a flushed, atomically renamed
`stable_dataset.json` activates the dataset on the next launch. A failure leaves
the running data unchanged. The old dataset and any interrupted staging remain
on disk; they are not merged into the restored one or silently deleted. Profile
switches update the pointer after restoration. Subsequent backups include the
active dataset's complete profile registry.

After restore, daily/Cycle reminders and automatic Health Connect step import
are off. Re-enable them deliberately on the destination. Existing scheduled
notifications and launcher-widget data are cleared best-effort. History and
saved reminder times are retained. No application ID or Dart package changes
are part of this feature.

Automated tests restore all store types across two profiles, compare nested
records and original keys, and cover images, consent reset, interrupted staging,
unsafe paths, damaged checksums and incomplete bundles using synthetic data.

## Legacy selective JSON / CSV

Choose **Legacy JSON / CSV** in **Export / Import App Data** to exchange
selected datasets. Each export produces a ZIP for the chosen format. Select
the same format before importing. Use **Full backup** for an installation
transfer, including all profiles, preferences and history.

## Zip layout

The default filename is `stable-export.zip`. The table lists the files for
each format. Save each ZIP under a distinct name if you want both.

| File                  | Format | Notes                                                              |
| --------------------- | ------ | ------------------------------------------------------------------ |
| `user_intake.json`    | JSON   | Canonical format the app re-imports from.                          |
| `user_intake.csv`     | CSV    | Flat companion to `user_intake.json` — same rows, flattened meal.  |
| `user_activity.json`  | JSON   | Canonical format the app re-imports from.                          |
| `user_activity.csv`   | CSV    | Flat companion to `user_activity.json`.                            |
| `user_tracked_day.json` | JSON | Canonical format the app re-imports from.                          |
| `user_tracked_day.csv`  | CSV  | Flat companion to `user_tracked_day.json`.                         |
| `user_recipes.json`   | JSON   | Recipes only. Nested-ingredient shape, no CSV counterpart.         |
| `weight_log.json`     | JSON   | Daily weight readings. No CSV counterpart.                         |
| `body_measurements.json` | JSON | Daily optional waist/hips/chest/arm/thigh/body-fat snapshots.      |
| `saved_meals.json`     | JSON   | Saved foods/custom meals plus Favorite and Rescue Library labels.  |
| `custom_activity_templates.json` | JSON | Saved activity templates. |
| `daily_steps.json`     | JSON   | Daily Health Connect step snapshots; optional in older backups.    |
| `daily_steps.csv`      | CSV    | Step totals for spreadsheets; emitted with CSV exports.            |

**Of the two legacy formats, only JSON includes photos.** User-attached photos are added
under `recipe_images/` and `meal_images/`, gathered from three places:
recipes, saved custom meals, and **the diary entries themselves**. That third
source is not redundant — a custom meal logged with *Save for next time* off
keeps its photo on the entry without leaving a saved meal behind, so
gathering only from the first two put the filename in the JSON and left the
bytes out of the zip. A photo reachable from more than one of the three is in
the bundle exactly once. A CSV export carries no photos and the importer does
not restore any, which is another reason to use JSON for anything you intend
to restore from.

User profile (height, weight, birthday, PAL, goal) is **not**
included in the legacy format — see `core/data/data_source/user_data_source.dart` for the box that
stores it.

The legacy CSV importer reads activities, food entries and tracked days.
Import into the intended profile. Repeated selective imports can add duplicate
entries.

## JSON schema

`daily_steps.json` contains an array of `{day, steps, readAtMs, offsetMinutes}`
objects. `day` is a `yyyy-MM-dd` diary day; `steps` is an absolute integer count;
`readAtMs` is the Health Connect read time in epoch milliseconds; `offsetMinutes`
is the configured diary boundary used for aggregation. Restore replaces the
snapshot for that day, keeping a newer existing read. It does not add counts or
change calorie/activity entries. Automatic-import consent is per profile and is
not exported or enabled by restoring a backup. The step CSV is for analysis;
use JSON to restore step history.

The JSON files are direct serializations of the Hive DBO classes via
`json_serializable`, so the source of truth lives in
`lib/core/data/dbo/`. The shapes below are summaries — fields may be added in
future versions, and unknown fields are ignored on import.

### `user_intake.json`

Array of intake records:

```jsonc
[
  {
    "id": "uuid-string",
    "unit": "g",                     // or "ml", "serving", ...
    "amount": 120.0,                 // numeric amount in `unit`
    "type": "breakfast",             // breakfast | lunch | dinner | snack
    "dateTime": "2026-05-13T08:15:00.000",
    "meal": {
      "code": "1234567890123",       // barcode or null
      "name": "Whole Milk",
      "brands": "Acme Dairy",
      "thumbnailImageUrl": null,
      "mainImageUrl": null,
      "url": null,
      "mealQuantity": "100",
      "mealUnit": "g",
      "servingQuantity": 250.0,
      "servingUnit": "ml",
      "servingSize": "250 ml",
      "source": "off",               // unknown | custom | off | fdc | recipe
      "nutriments": {
        "energyKcal100": 61.0,
        "carbohydrates100": 4.8,
        "fat100": 3.3,
        "proteins100": 3.2,
        "sugars100": 5.1,
        "saturatedFat100": 1.9,
        "fiber100": 0.0,
        // Optional extended fields (#237):
        "monounsaturatedFat100": null,
        "polyunsaturatedFat100": null,
        "transFat100": null,
        "cholesterol100": null,
        "sodium100": null,
        "potassium100": null,
        "magnesium100": null,
        "calcium100": null,
        "iron100": null,
        "zinc100": null,
        "phosphorus100": null,
        "vitaminA100": null,
        "vitaminC100": null,
        "vitaminD100": null,
        "vitaminB6100": null,
        "vitaminB12100": null,
        "niacin100": null
      }
    }
  }
]
```

### `user_activity.json`

Array of logged physical-activity records:

```jsonc
[
  {
    "id": "uuid-string",
    "duration": 45.0,                // minutes
    "burnedKcal": 320.0,
    "date": "2026-05-13T18:00:00.000",
    "physicalActivityDBO": {
      "code": "01010",               // 2024 Adult Compendium code
      "specificActivity": "Running, 8 km/h",
      "description": "Running, 8 km/h (7.5 min/km)",
      "mets": 8.3,
      "tags": ["cardio", "outdoor"],
      "type": "running"              // bicycling | conditioningExercise | dancing | running | sport | waterActivities | winterActivities
    }
  }
]
```

### `user_tracked_day.json`

Array of per-day calorie/macro totals:

```jsonc
[
  {
    "day": "2026-05-13T00:00:00.000",
    "calorieGoal": 2200.0,
    "caloriesTracked": 1850.0,
    "carbsGoal": 330.0,
    "carbsTracked": 270.0,
    "fatGoal": 61.0,
    "fatTracked": 55.0,
    "proteinGoal": 110.0,
    "proteinTracked": 95.0
  }
]
```

### `user_recipes.json`

Array of recipe records, each holding an `ingredients` list referencing
external food items by code. The nested-ingredient shape makes CSV a poor fit
here, so recipes ship as JSON only. See `lib/core/data/dbo/recipe_dbo.dart`
for the precise field list.

### `body_measurements.json`

An array of one optional body-measurement snapshot per calendar day. Lengths
are stored canonically in centimetres regardless of the display-unit setting;
body fat is stored as a percentage. Any measurement field can be `null`.

```jsonc
[
  {
    "date": "2026-08-20T00:00:00.000",
    "waistCm": 78.2,
    "hipsCm": 97.1,
    "chestCm": null,
    "armCm": 31.0,
    "thighCm": null,
    "bodyFatPercent": 21.3,
    "note": "Feeling stronger"
  }
]
```

### `saved_meals.json`

An array of saved food snapshots. It uses the same meal object shape embedded
inside `user_intake.json`, with two additional optional booleans:
`isFavorite` and `isRescue`. Older backups without this file remain compatible.

## CSV schema

All CSV files use UTF-8, comma as the field separator, `\n` as the line
terminator, and the same minimal quoting rules as the existing CSV importer
(`lib/core/utils/csv_row_parser.dart`):

- A cell is wrapped in double quotes when it contains `,`, `"`, `\n`, or `\r`.
- Embedded double quotes inside a quoted cell are escaped by doubling: `""`.
- Empty cells represent `null` for nullable columns.
- Numeric cells accept `.` or `,` as the decimal mark; the exporter always
  writes `.`.
- Date/time cells are ISO-8601 strings (`DateTime.toIso8601String()`).

Column **order** in the exported CSV matches the table below, but the parser
is **header-driven**, so external tooling can re-order columns freely.
Header lookup is case-insensitive.

### `user_intake.csv`

| Column                          | Type   | Required | Notes                                          |
| ------------------------------- | ------ | -------- | ---------------------------------------------- |
| `id`                            | string | yes      | Intake UUID.                                   |
| `date_time`                     | string | yes      | ISO-8601 timestamp.                            |
| `type`                          | enum   | yes      | `breakfast` / `lunch` / `dinner` / `snack`.    |
| `amount`                        | number | yes      | Quantity logged.                               |
| `unit`                          | string | yes      | e.g. `g`, `ml`, `serving`.                     |
| `meal_code`                     | string | no       | Barcode / FDC ID; empty for custom foods.      |
| `meal_name`                     | string | no       |                                                |
| `meal_brands`                   | string | no       |                                                |
| `meal_source`                   | enum   | no       | `unknown` / `custom` / `off` / `fdc` / `recipe`. |
| `meal_quantity`                 | string | no       | e.g. `100`.                                    |
| `meal_unit`                     | string | no       | e.g. `g`.                                      |
| `meal_serving_quantity`         | number | no       |                                                |
| `meal_serving_unit`             | string | no       |                                                |
| `meal_serving_size`             | string | no       | Human-readable size.                           |
| `meal_thumbnail_url`            | string | no       |                                                |
| `meal_main_image_url`           | string | no       |                                                |
| `meal_url`                      | string | no       |                                                |
| `kcal_per_100g`                 | number | no       | All `*_per_100g` columns are nutriment values per 100 g of the food, not per logged portion. |
| `carbs_per_100g`                | number | no       |                                                |
| `fat_per_100g`                  | number | no       |                                                |
| `protein_per_100g`              | number | no       |                                                |
| `sugars_per_100g`               | number | no       |                                                |
| `saturated_fat_per_100g`        | number | no       |                                                |
| `fiber_per_100g`                | number | no       |                                                |
| `monounsaturated_fat_per_100g`  | number | no       | Extended lipid profile (#237).                 |
| `polyunsaturated_fat_per_100g`  | number | no       |                                                |
| `trans_fat_per_100g`            | number | no       |                                                |
| `cholesterol_per_100g`          | number | no       | mg.                                            |
| `sodium_per_100g`               | number | no       | mg.                                            |
| `potassium_per_100g`            | number | no       | mg.                                            |
| `magnesium_per_100g`            | number | no       | mg.                                            |
| `calcium_per_100g`              | number | no       | mg.                                            |
| `iron_per_100g`                 | number | no       | mg.                                            |
| `zinc_per_100g`                 | number | no       | mg.                                            |
| `phosphorus_per_100g`           | number | no       | mg.                                            |
| `vitamin_a_per_100g`            | number | no       | µg RAE.                                        |
| `vitamin_c_per_100g`            | number | no       | mg.                                            |
| `vitamin_d_per_100g`            | number | no       | µg.                                            |
| `vitamin_b6_per_100g`           | number | no       | mg.                                            |
| `vitamin_b12_per_100g`          | number | no       | µg.                                            |
| `niacin_per_100g`               | number | no       | mg (B3).                                       |

### `user_activity.csv`

| Column              | Type   | Required | Notes                                                                  |
| ------------------- | ------ | -------- | ---------------------------------------------------------------------- |
| `id`                | string | yes      | UUID.                                                                  |
| `date`              | string | yes      | ISO-8601 timestamp.                                                    |
| `duration`          | number | yes      | Minutes.                                                               |
| `burned_kcal`       | number | yes      |                                                                        |
| `activity_code`     | string | yes      | 2024 Adult Compendium code.                                            |
| `specific_activity` | string | yes      | Human-readable activity name.                                          |
| `description`       | string | yes      |                                                                        |
| `mets`              | number | yes      | MET value.                                                             |
| `tags`              | string | no       | Pipe-separated (`outdoor|cardio`) so the cell stays single-field.      |
| `type`              | enum   | yes      | `bicycling` / `conditioningExercise` / `dancing` / `running` / `sport` / `waterActivities` / `winterActivities`. |

### `user_tracked_day.csv`

| Column              | Type   | Required | Notes                                |
| ------------------- | ------ | -------- | ------------------------------------ |
| `day`               | string | yes      | ISO-8601 date (start of day).        |
| `calorie_goal`      | number | yes      |                                      |
| `calories_tracked`  | number | yes      |                                      |
| `carbs_goal`        | number | no       | g.                                   |
| `carbs_tracked`     | number | no       | g.                                   |
| `fat_goal`          | number | no       | g.                                   |
| `fat_tracked`       | number | no       | g.                                   |
| `protein_goal`      | number | no       | g.                                   |
| `protein_tracked`   | number | no       | g.                                   |

## Round-trip guarantee

The CSV files round-trip cleanly through
`lib/core/utils/csv_data_exporter.dart` — exporting a list of DBOs and parsing
the resulting CSV yields structurally equal DBOs (modulo
empty-string-vs-null normalisation on nullable fields). The unit test
`test/unit_test/csv_data_exporter_test.dart` pins this behaviour.

The in-app CSV importer expects `user_activity.csv`, `user_intake.csv` and
`user_tracked_day.csv` together. The step CSV is for analysis only.

## Storing copies

Exports contain private data in ordinary ZIP files. If you use a sync tool,
check which devices and accounts can read the destination folder. Deleting
the app does not remove copies you saved elsewhere.
