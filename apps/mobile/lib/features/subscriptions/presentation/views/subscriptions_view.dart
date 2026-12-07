import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/ist_date.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/snack.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/subscription_models.dart';
import '../subscriptions_cubit.dart';
import 'addon_sheet.dart';
import 'create_subscription_sheet.dart';

class SubscriptionsView extends StatelessWidget {
  const SubscriptionsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My subscriptions'),
        actions: [
          IconButton(
            tooltip: 'One-time add-on',
            icon: const Icon(LucideIcons.calendarPlus),
            onPressed: () => _openAddon(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreate(context),
        icon: const Icon(LucideIcons.plus),
        label: const Text('Add'),
      ),
      body: BlocBuilder<SubscriptionsCubit, SubscriptionsState>(
        builder: (context, state) {
          if (state.status == SubStatus.loading) return const LoadingView();
          if (state.status == SubStatus.error) {
            return ErrorRetry(
              message: state.error ?? 'Could not load subscriptions.',
              onRetry: () => context.read<SubscriptionsCubit>().load(),
            );
          }
          if (state.items.isEmpty) {
            return EmptyView(
              icon: LucideIcons.milk,
              message: 'No subscriptions yet.\nAdd your first daily delivery.',
            );
          }
          return RefreshIndicator(
            onRefresh: () => context.read<SubscriptionsCubit>().load(),
            child: ListView(
              children: [
                ContentContainer(
                  child: Column(
                    children: [
                      for (final s in state.items) ...[
                        _SubscriptionCard(s),
                        const SizedBox(height: AppSpace.md),
                      ],
                      const SizedBox(height: 72),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openCreate(BuildContext context) {
    final cubit = context.read<SubscriptionsCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const CreateSubscriptionSheet(),
      ),
    );
  }

  void _openAddon(BuildContext context) {
    final cubit = context.read<SubscriptionsCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const AddonSheet(),
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard(this.sub);
  final Subscription sub;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.product.name,
                      style: TextStyle(
                        fontSize: AppFont.bodyLg,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Money.compact(sub.product.pricePaise)} · ${sub.product.unitLabel}',
                      style: TextStyle(color: p.textSecondary, fontSize: AppFont.small),
                    ),
                  ],
                ),
              ),
              StatusPill(
                sub.isActive ? 'Active' : (sub.isPaused ? 'Paused' : 'Cancelled'),
                tone: sub.isActive
                    ? PillTone.success
                    : (sub.isPaused ? PillTone.warning : PillTone.neutral),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Row(
            children: [
              Icon(LucideIcons.repeat, size: 14, color: p.textTertiary),
              const SizedBox(width: 6),
              Text(sub.frequencyLabel,
                  style: TextStyle(color: p.textSecondary, fontSize: AppFont.small)),
            ],
          ),
          const Divider(height: AppSpace.xl),
          Row(
            children: [
              Text('Quantity',
                  style: TextStyle(color: p.textSecondary, fontSize: AppFont.body)),
              const Spacer(),
              _QtyStepper(sub: sub),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _skipDay(context),
                  icon: const Icon(LucideIcons.calendarOff, size: 18),
                  label: const Text('Skip a day'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _togglePause(context),
                  icon: Icon(sub.isPaused ? LucideIcons.play : LucideIcons.pause,
                      size: 18),
                  label: Text(sub.isPaused ? 'Resume' : 'Pause'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    foregroundColor: sub.isPaused ? p.success : p.warning,
                    side: BorderSide(
                        color: (sub.isPaused ? p.success : p.warning)
                            .withValues(alpha: 0.4)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _togglePause(BuildContext context) async {
    final cubit = context.read<SubscriptionsCubit>();
    try {
      final msg = await cubit.setStatus(sub.id, sub.isPaused ? 'ACTIVE' : 'PAUSED');
      if (context.mounted) context.toast(msg);
    } on Failure catch (f) {
      if (context.mounted) context.toast(f.message, danger: true);
    }
  }

  Future<void> _skipDay(BuildContext context) async {
    final cubit = context.read<SubscriptionsCubit>();
    final tomorrow = Ist.nowIst().add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: tomorrow,
      firstDate: tomorrow,
      lastDate: tomorrow.add(const Duration(days: 60)),
      helpText: 'Pick a day to skip',
    );
    if (picked == null) return;
    final date = Ist.dateString(picked);
    try {
      await cubit.skip(sub.id, date);
      if (context.mounted) context.toast('Skipped ${Ist.pretty(date)}');
    } on Failure catch (f) {
      if (context.mounted) context.toast(f.message, danger: true);
    }
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({required this.sub});
  final Subscription sub;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Future<void> change(int delta) async {
      final next = sub.quantity + delta;
      if (next < 1) return;
      final cubit = context.read<SubscriptionsCubit>();
      try {
        final msg = await cubit.changeQuantity(sub.id, next);
        if (context.mounted) context.toast(msg);
      } on Failure catch (f) {
        if (context.mounted) context.toast(f.message, danger: true);
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: sub.quantity > 1 ? () => change(-1) : null,
            icon: const Icon(LucideIcons.minus, size: 18),
            visualDensity: VisualDensity.compact,
          ),
          Text('${sub.quantity}',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: p.textPrimary, fontSize: AppFont.bodyLg)),
          IconButton(
            onPressed: () => change(1),
            icon: const Icon(LucideIcons.plus, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
