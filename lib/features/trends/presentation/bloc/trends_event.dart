part of 'trends_bloc.dart';

abstract class TrendsEvent extends Equatable {
  const TrendsEvent();

  @override
  List<Object?> get props => [];
}

class LoadTrendsEvent extends TrendsEvent {
  /// Chart window in days (7, 30, 90 or 0 for All). The food streak and
  /// weekly nutrient summary are independent of this selection.
  final int rangeDays;

  const LoadTrendsEvent({this.rangeDays = 7});

  @override
  List<Object?> get props => [rangeDays];
}
