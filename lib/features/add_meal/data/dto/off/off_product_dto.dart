// ignore_for_file: non_constant_identifier_names

import 'package:json_annotation/json_annotation.dart';
import 'package:opennutritracker/core/utils/supported_language.dart';
import 'package:opennutritracker/features/add_meal/data/dto/off/off_product_nutriments_dto.dart';

part 'off_product_dto.g.dart';

// Search-a-licious tags each brand with the "no language" prefix, e.g.
// `xx:Nutella` or `xx:德青源`. It is part of the tag, not the brand name.
final _brandLanguagePrefix = RegExp(r'^xx:');

String? _joinBrands(Iterable<String> brands) {
  final parts = brands
      .map((e) => e.trim().replaceFirst(_brandLanguagePrefix, '').trim())
      .where((e) => e.isNotEmpty);
  return parts.isEmpty ? null : parts.join(', ');
}

/// [brands] as an older version saved them, without the `xx:` it kept from
/// Search-a-licious. Anything saved without one is returned unchanged.
String? withoutBrandLanguagePrefix(String? brands) {
  if (brands == null || !brands.contains('xx:')) return brands;
  return _joinBrands(brands.split(', '));
}

String? _brandsFromJson(dynamic value) {
  if (value == null) return null;
  if (value is List) return _joinBrands(value.nonNulls.map((e) => '$e'));
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

@JsonSerializable()
class OFFProductDTO {
  final String? code;
  final String? product_name;
  final String? product_name_en;
  final String? product_name_fr;
  final String? product_name_de;
  final String? product_name_cs;
  final String? product_name_it;
  final String? product_name_sk;
  final String? product_name_tr;
  final String? product_name_pl;
  final String? product_name_ru;
  final String? product_name_zh;
  final String? product_name_uk;

  // Search-a-licious returns brands as a list, the v2 product endpoint as a
  // comma-separated string; normalise both to a single display string.
  @JsonKey(fromJson: _brandsFromJson)
  final String? brands;

  final String? image_front_thumb_url;
  final String? image_front_url;
  final String? image_ingredients_url;
  final String? image_nutrition_url;
  final String? image_url;

  final String? url;

  final String? quantity;
  final dynamic product_quantity; // Can either be int or String
  final dynamic serving_quantity; // Can either be int or String
  final String? serving_size; // E.g. 2 Tbsp (32 g)
  // OFF-normalised unit of serving_quantity ('g' or 'ml'). Preferred
  // source for the product's entry unit; only the v2 product endpoint
  // carries it (absent from the Search-a-licious projection).
  final String? serving_quantity_unit;

  // Open Food Facts' precomputed ranking key (a composite of scan popularity,
  // data completeness and quality). Higher is better; null/absent for sparse
  // or never-scanned products. Used to re-rank text-search results so popular,
  // well-maintained products surface first. Only present on Search-a-licious
  // results — the v2 barcode endpoint omits it, which is fine (single product).
  final num? popularity_key;

  // Open Food Facts country tags (e.g. `en:united-kingdom`). Used to softly
  // boost products sold in the user's country up the search ranking. Only
  // present on Search-a-licious results.
  final List<String>? countries_tags;

  final OFFProductNutrimentsDTO? nutriments;

  String? getLocaleName(SupportedLanguage language) {
    final localized = switch (language) {
      SupportedLanguage.en => product_name_en,
      SupportedLanguage.cs => product_name_cs,
      SupportedLanguage.de => product_name_de,
      SupportedLanguage.it => product_name_it,
      SupportedLanguage.pl => product_name_pl,
      SupportedLanguage.ru => product_name_ru,
      SupportedLanguage.sk => product_name_sk,
      SupportedLanguage.tr => product_name_tr,
      SupportedLanguage.uk => product_name_uk,
      SupportedLanguage.zh => product_name_zh,
    };
    for (final name in [
      localized,
      product_name,
      product_name_en,
      product_name_fr,
      product_name_de,
    ]) {
      if (name != null && name.trim().isNotEmpty) return name;
    }
    return null;
  }

  OFFProductDTO({
    required this.code,
    required this.product_name,
    required this.product_name_en,
    required this.product_name_fr,
    required this.product_name_de,
    this.product_name_cs,
    this.product_name_it,
    this.product_name_sk,
    this.product_name_tr,
    this.product_name_pl,
    this.product_name_ru,
    this.product_name_zh,
    this.product_name_uk,
    required this.brands,
    required this.image_front_thumb_url,
    required this.image_front_url,
    required this.image_ingredients_url,
    required this.image_nutrition_url,
    required this.image_url,
    required this.url,
    required this.quantity,
    required this.product_quantity,
    required this.serving_quantity,
    required this.serving_size,
    this.serving_quantity_unit,
    required this.nutriments,
    this.popularity_key,
    this.countries_tags,
  });

  factory OFFProductDTO.fromJson(Map<String, dynamic> json) =>
      _$OFFProductDTOFromJson(json);

  Map<String, dynamic> toJson() => _$OFFProductDTOToJson(this);
}
