import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/ist_date.dart';
import '../data/subscription_models.dart';
import '../data/subscriptions_repository.dart';

class CalendarState extends Equatable {
  const CalendarState({
    required this.month, // first day of the visible month (local DateTime)
    this.loading = true,
    this.statusByDate = const {},
    this.error,
  });

  final DateTime month;
  final bool loading;
  final Map<String, String> statusByDate; // "yyyy-MM-dd" -> status
  final String? error;

  CalendarState copyWith({
    DateTime? month,
    bool? loading,
    Map<String, String>? statusByDate,
    String? error,
  }) =>
      CalendarState(
        month: month ?? this.month,
        loading: loading ?? this.loading,
        statusByDate: statusByDate ?? this.statusByDate,
        error: error,
      );

  String get monthLabel => DateFormat('MMMM yyyy').format(month);

  @override
  List<Object?> get props => [month, loading, statusByDate, error];
}

class CalendarCubit extends Cubit<CalendarState> {
  CalendarCubit(this._repo)
      : super(CalendarState(month: _firstOfMonth(Ist.nowIst())));

  final SubscriptionsRepository _repo;

  static DateTime _firstOfMonth(DateTime d) => DateTime(d.year, d.month, 1);

  Future<void> load() async {
    emit(state.copyWith(loading: true, error: null));
    final first = state.month;
    final last = DateTime(first.year, first.month + 1, 0); // last day of month
    try {
      final days = await _repo.calendar(
        Ist.dateString(first),
        Ist.dateString(last),
      );
      emit(state.copyWith(
        loading: false,
        statusByDate: {for (final CalendarDay d in days) d.date: d.status},
      ));
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> nextMonth() async {
    emit(state.copyWith(
        month: DateTime(state.month.year, state.month.month + 1, 1)));
    await load();
  }

  Future<void> prevMonth() async {
    emit(state.copyWith(
        month: DateTime(state.month.year, state.month.month - 1, 1)));
    await load();
  }
}
