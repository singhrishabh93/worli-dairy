import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/di/app_di.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/ist_date.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_card.dart';
import '../calendar_cubit.dart';

class CalendarView extends StatelessWidget {
  const CalendarView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<CalendarCubit>()..load(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Delivery calendar')),
        body: BlocBuilder<CalendarCubit, CalendarState>(
          builder: (context, state) {
            final cubit = context.read<CalendarCubit>();
            return ListView(
              children: [
                ContentContainer(
                  child: Column(
                    children: [
                      _MonthHeader(
                        label: state.monthLabel,
                        onPrev: cubit.prevMonth,
                        onNext: cubit.nextMonth,
                      ),
                      const SizedBox(height: AppSpace.md),
                      AppCard(
                        child: state.loading
                            ? const Padding(
                                padding: EdgeInsets.all(40),
                                child: Center(child: CircularProgressIndicator()),
                              )
                            : _MonthGrid(state: state),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      const _Legend(),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.label, required this.onPrev, required this.onNext});
  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        IconButton(onPressed: onPrev, icon: const Icon(LucideIcons.chevronLeft)),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: AppFont.bodyLg,
                fontWeight: FontWeight.w700,
                color: p.textPrimary),
          ),
        ),
        IconButton(onPressed: onNext, icon: const Icon(LucideIcons.chevronRight)),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.state});
  final CalendarState state;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final first = state.month;
    final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
    // Sunday = 0 column.
    final leading = first.weekday % 7;
    const headers = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    final cells = <Widget>[];
    for (int i = 0; i < leading; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(first.year, first.month, d);
      final key = Ist.dateString(date);
      cells.add(_DayCell(day: d, status: state.statusByDate[key] ?? 'none'));
    }

    return Column(
      children: [
        Row(
          children: [
            for (final h in headers)
              Expanded(
                child: Center(
                  child: Text(h,
                      style: TextStyle(
                          color: p.textTertiary,
                          fontSize: AppFont.caption,
                          fontWeight: FontWeight.w700)),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: cells,
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.status});
  final int day;
  final String status;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Color bg = Colors.transparent;
    Color fg = p.textSecondary;
    switch (status) {
      case 'delivered':
        bg = p.success.withValues(alpha: 0.15);
        fg = p.success;
        break;
      case 'not_delivered':
        bg = p.danger.withValues(alpha: 0.15);
        fg = p.danger;
        break;
      case 'scheduled':
        bg = p.brand.withValues(alpha: 0.12);
        fg = p.brand;
        break;
      case 'skipped':
        bg = p.surfaceMuted;
        fg = p.textTertiary;
        break;
    }
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      alignment: Alignment.center,
      child: Text('$day',
          style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: AppFont.small)),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget dot(Color c, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: p.textSecondary, fontSize: AppFont.small)),
          ],
        );
    return Wrap(
      spacing: AppSpace.lg,
      runSpacing: AppSpace.sm,
      alignment: WrapAlignment.center,
      children: [
        dot(p.success, 'Delivered'),
        dot(p.brand, 'Scheduled'),
        dot(p.danger, 'Not delivered'),
        dot(p.textTertiary, 'Skipped'),
      ],
    );
  }
}
