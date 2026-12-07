import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/snack.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/offer_models.dart';
import '../offers_cubit.dart';

class OffersView extends StatelessWidget {
  const OffersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Offers & rewards')),
      body: BlocBuilder<OffersCubit, OffersState>(
        builder: (context, state) {
          if (state.status == OffersStatus.loading) return const LoadingView();
          if (state.status == OffersStatus.error) {
            return ErrorRetry(
              message: state.error ?? 'Could not load offers.',
              onRetry: () => context.read<OffersCubit>().load(),
            );
          }
          return RefreshIndicator(
            onRefresh: () => context.read<OffersCubit>().load(),
            child: ListView(
              children: [
                ContentContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (state.streak != null) _StreakCard(state.streak!),
                      const SizedBox(height: AppSpace.xl),
                      Text('Available offers',
                          style: TextStyle(
                              fontSize: AppFont.bodyLg,
                              fontWeight: FontWeight.w700,
                              color: context.palette.textPrimary)),
                      const SizedBox(height: AppSpace.sm),
                      if (state.offers.isEmpty)
                        EmptyView(
                            icon: LucideIcons.tag, message: 'No active offers right now.')
                      else
                        for (final o in state.offers) ...[
                          _OfferCard(o),
                          const SizedBox(height: AppSpace.md),
                        ],
                      const SizedBox(height: AppSpace.xl),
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
}

class _StreakCard extends StatelessWidget {
  const _StreakCard(this.streak);
  final StreakSummary streak;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final progress = (streak.nextMilestone != null && streak.nextMilestone! > 0)
        ? (streak.streak / streak.nextMilestone!).clamp(0.0, 1.0)
        : 1.0;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.flame, color: p.accent),
              const SizedBox(width: AppSpace.sm),
              Text('${streak.streak}-day streak',
                  style: TextStyle(
                      fontSize: AppFont.title,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary)),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: p.surfaceMuted,
              valueColor: AlwaysStoppedAnimation(p.accent),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            streak.daysToNext != null && streak.nextMilestone != null
                ? '${streak.daysToNext} more deliveries to the ${streak.nextMilestone}-day reward'
                : 'All milestones reached — amazing!',
            style: TextStyle(color: p.textSecondary, fontSize: AppFont.small),
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard(this.offer);
  final ConsumerOffer offer;

  String get _subtitle {
    switch (offer.type) {
      case 'RECHARGE_BONUS':
        return 'Get ${Money.compact(offer.valuePaise)} on recharge of ${Money.compact(offer.thresholdPaise)}';
      case 'SIGNUP_TRIAL':
        return 'First ${offer.trialDays} days of milk at ${Money.compact(offer.valuePaise)}/unit';
      case 'PREPAID_FREE_DAYS':
        return '${offer.trialDays} free days on ${Money.compact(offer.thresholdPaise)} prepaid';
      default:
        return '';
    }
  }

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
                child: Text(offer.title,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: AppFont.bodyLg,
                        color: p.textPrimary)),
              ),
              if (offer.code != null)
                StatusPill(offer.code!, tone: PillTone.accent),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(_subtitle,
              style: TextStyle(color: p.textSecondary, fontSize: AppFont.body)),
          if (offer.isTrial) ...[
            const SizedBox(height: AppSpace.md),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: offer.eligible ? 'Claim trial' : 'Not eligible',
                onPressed:
                    offer.eligible ? () => _claim(context) : null,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _claim(BuildContext context) async {
    try {
      final title = await context.read<OffersCubit>().claimTrial(offer.id);
      if (context.mounted) context.toast('Activated: $title');
    } on Failure catch (f) {
      if (context.mounted) context.toast(f.message, danger: true);
    }
  }
}
