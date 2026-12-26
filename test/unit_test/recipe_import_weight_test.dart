import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/save_recipe_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_recipes_csv_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_recipes_json_usecase.dart';

class _Recipes extends Fake implements RecipeRepository {
  final saved = <RecipeEntity>[];

  @override
  Future<void> saveRecipe(RecipeEntity recipe) async {
    saved.add(recipe);
  }
}

void main() {
  for (final json in [true, false]) {
    final label = json ? 'JSON' : 'CSV';
    late _Recipes repository;

    setUp(() {
      repository = _Recipes();
    });

    Future<void> importWeight(String weight) async {
      final save = SaveRecipeUseCase(
        repository,
        ComputeRecipeNutritionUseCase(),
      );
      if (json) {
        await ImportRecipesJsonUsecase(save).importContent(
          jsonEncode({
            'name': 'Soup',
            if (weight.isNotEmpty) 'totalWeight': weight,
            'ingredients': [
              {'name': 'Stock', 'unit': 'g', 'amount': 800, 'kcalPer100': 90},
            ],
          }),
        );
      } else {
        await ImportRecipesCsvUsecase(save).importContent(
          'recipe_name,recipe_total_weight_g,ingredient_name,ingredient_unit,ingredient_amount,ingredient_kcal_100\n'
          'Soup,$weight,Stock,g,800,90\n'
          'Soup,700,Water,g,100,0\n',
        );
      }
    }

    test(
      '$label preserves cooked weight and recomputes energy on save',
      () async {
        await importWeight('720');
        final recipe = repository.saved.single;
        expect(recipe.totalWeightG, 720);
        expect(
          recipe.aggregatedNutrimentsPer100.energyKcal100,
          closeTo(100, 0.001),
        );
      },
    );

    test('$label rejects invalid weights for the whole recipe', () async {
      for (final invalid in ['0', '-42', 'NaN', 'Infinity', 'bad']) {
        await importWeight(invalid);
      }
      expect(repository.saved, isEmpty);
    });
  }
}
