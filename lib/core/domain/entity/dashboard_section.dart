/// The declaration order is the original Today layout. Names are persisted,
/// so reordering the default or translating a label never changes a saved id.
enum DashboardSection {
  water,
  fasting,
  energy,
  macros,
  breakfast,
  lunch,
  dinner,
  snack,
  activity;

  bool get isList => switch (this) {
    water || fasting || energy || macros => false,
    breakfast || lunch || dinner || snack || activity => true,
  };

  /// Ignore removed or duplicate ids and append any newly available sections.
  static List<DashboardSection> fromNames(Iterable<String>? names) {
    if (names == null) return values;
    final known = values.asNameMap();
    return List.unmodifiable({
      for (final name in names)
        if (known[name] case final section?) section,
      ...values,
    });
  }
}
