import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:opennutritracker/core/domain/usecase/save_recipe_usecase.dart';
import 'package:opennutritracker/core/utils/csv_recipe_importer.dart';

class ImportRecipesCsvResult {
  final int imported;
  final int skippedRows;
  final List<String> errorMessages;

  const ImportRecipesCsvResult({
    required this.imported,
    required this.skippedRows,
    required this.errorMessages,
  });
}

/// Picks a CSV file from disk, parses it via [CsvRecipeImporter], and
/// persists each recipe via [SaveRecipeUseCase] (which re-aggregates
/// nutrition so values are consistent with the rest of the recipe flows).
class ImportRecipesCsvUsecase {
  final SaveRecipeUseCase _saveRecipeUseCase;

  ImportRecipesCsvUsecase(this._saveRecipeUseCase);

  /// Returns null when the user cancelled the file picker.
  Future<ImportRecipesCsvResult?> importFromPickedFile() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    if (picked == null || picked.files.single.path == null) {
      return null;
    }

    final file = File(picked.files.single.path!);
    final content = await file.readAsString(encoding: utf8);

    return importContent(content);
  }

  Future<ImportRecipesCsvResult> importContent(String content) async {
    final parseResult = CsvRecipeImporter.parse(content);

    for (final recipe in parseResult.recipes) {
      await _saveRecipeUseCase.save(
        recipe,
        totalWeightOverridden: recipe.hasManualWeight,
      );
    }

    return ImportRecipesCsvResult(
      imported: parseResult.recipes.length,
      skippedRows: parseResult.errors.length,
      errorMessages: parseResult.errors,
    );
  }
}
