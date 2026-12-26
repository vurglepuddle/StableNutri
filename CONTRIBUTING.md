# Contributing to Stable

See [Getting started](GettingStarted.md) for Windows and Android setup.
Use the Flutter version in [`.fvmrc`](.fvmrc).

## Working branches

Create a branch from the latest `stable` and target `stable` when opening
a pull request. The `main` and `develop` branches are upstream references.

```sh
git fetch origin
git switch -c feature/short-name origin/stable
```

Keep changes focused and link any related issue. Use synthetic data in
tests, screenshots and bug reports. Keep private exports, credentials,
signing keys and generated environment files out of Git.

## Localisation

1. Add the English message in `lib/l10n/intl_en.arb` and translate it in
   the other nine locale files. For a parameterised message, declare the
   placeholders and their types in its English `@key` block in call order.
2. Run `flutter gen-l10n` or `just gen_l10n`. The generated Dart files in
   `lib/generated/` are ignored by Git. Make edits in the ARB sources.
3. Check that `l10n_untranslated.json` contains `{}`. Try the affected
   layout at larger text sizes and with longer translations.

## Code generation

Run `dart run build_runner build` or `just build` after changing Hive or
JSON models. Review and commit the corresponding tracked adapters. CI
regenerates the models and checks for drift.

## Formatting and tests

- Use Dart's default 80-column format. Run `dart format` on the changed
  files or use `just format` for the project targets.
- Add a focused regression test for a bug. For a quick local check, run
  `flutter test path/to/the_test.dart`.
- [Stable checks](https://github.com/vurglepuddle/StableNutri/actions/workflows/stable.yml)
  runs generation, translation checks, formatting, analysis, the full Flutter
  test suite and an Android debug build on GitHub. Review both jobs on the
  latest commit. `just ci` is available for a local Dart and Flutter check.

## Commit messages

Use a short imperative subject line. These examples include an optional type and scope.

```
feat(activity): add high-intensity interval exercise
fix(home): correct kcal budget after onboarding
i18n(activity): wire HIIT codes 02210/02214 to translated strings
```

A body explaining the *why* is welcome but not required for small changes.

## Platform support

Stable targets Android and iOS. Check new dependencies on both platforms
and provide a fallback for platform-specific features. Request only the
permissions a feature needs and explain why each one is used.

For questions about a proposed change, open an issue or a draft pull request.
