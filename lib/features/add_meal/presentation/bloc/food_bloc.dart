import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/usecase/search_products_usecase.dart';
import 'package:opennutritracker/features/add_meal/presentation/bloc/search_debounce.dart';

part 'food_event.dart';

part 'food_state.dart';

class FoodBloc extends Bloc<FoodEvent, FoodState> {
  final log = Logger('FoodBloc');

  final SearchProductsUseCase _searchProductUseCase;
  final GetConfigUsecase _getConfigUsecase;

  String _searchString = "";

  /// The last query whose results actually made it to the UI. See
  /// [ProductsBloc] — only a successful emit registers here, so failed or
  /// restart-cancelled runs never block a retype of the same query.
  String? _completedQuery;
  int _request = 0;

  FoodBloc(this._searchProductUseCase, this._getConfigUsecase)
    : super(FoodInitial()) {
    on<LoadFoodEvent>(
      (event, emit) => _loadFood(event.searchString, emit, force: true),
    );
    on<SearchFoodInputChangedEvent>(
      (event, emit) => _loadFood(event.searchString, emit),
      transformer: debounceRestartable(searchDebounceDuration),
    );
    on<RefreshFoodEvent>(
      (event, emit) => _loadFood(_searchString, emit, force: true),
    );
  }

  /// Shared search routine for the immediate and debounced events. See
  /// [ProductsBloc] for the rationale behind [force], the min-length
  /// guard, the no-blank behaviour, and the completed-query dedup.
  Future<void> _loadFood(
    String searchString,
    Emitter<FoodState> emit, {
    bool force = false,
  }) async {
    if (searchString.trim().length < minQueryLength) {
      _request++;
      _searchString = searchString;
      _completedQuery = null;
      if (state is! FoodInitial) emit(FoodInitial());
      return;
    }
    if (!force && searchString == _completedQuery) {
      return;
    }
    // Explicit submit, retry and debounced edits have separate event streams.
    // A late response from one must never replace a newer query in another.
    final request = ++_request;
    _completedQuery = null;
    _searchString = searchString;
    // See ProductsBloc: keep visible results during a refinement, but an
    // empty list blanks to the spinner rather than a premature "no results".
    final current = state;
    if (current is! FoodLoadedState || current.food.isEmpty) {
      emit(FoodLoadingState());
    }
    try {
      final config = await _getConfigUsecase.getConfig();
      final local = await _searchProductUseCase.searchFDCFoodByString(
        searchString,
        skipRemote: true,
      );
      if (emit.isDone || request != _request) return;
      if (local.meals.isNotEmpty) {
        emit(
          FoodLoadedState(
            food: local.meals,
            usesImperialUnits: config.usesImperialFoodUnits,
            query: searchString,
          ),
        );
      }
      final result = await _searchProductUseCase.searchFDCFoodByString(
        searchString,
      );
      if (emit.isDone || request != _request) return;
      emit(
        FoodLoadedState(
          food: result.meals,
          usesImperialUnits: config.usesImperialFoodUnits,
          remoteSourceEmpty: result.remoteSourceEmpty,
          remoteFailed: result.remoteFailed,
          query: searchString,
        ),
      );
      if (!result.remoteFailed) _completedQuery = searchString;
    } catch (error) {
      if (emit.isDone || request != _request) return;
      log.severe(error);
      _completedQuery = null;
      if (!emit.isDone) emit(FoodFailedState());
    }
  }
}
