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
    final done = streak.daysToNext == null || streak.nextMilestone == null;
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            p.accent.withValues(alpha: 0.18),
            p.brand.withValues(alpha: 0.10),
          ],
        ),
        border: Border.all(color: p.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.accent,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(LucideIcons.flame,
                    color: Colors.white, size: 26),
              ),
              const SizedBox(width: AppSpace.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('${streak.streak}',
                          style: TextStyle(
                              fontSize: AppFont.h1,
                              fontWeight: FontWeight.w800,
                              height: 1,
                              color: p.textPrimary)),
                      const SizedBox(width: 4),
                      Text('day streak',
                          style: TextStyle(
                              fontSize: AppFont.body,
                              fontWeight: FontWeight.w600,
                              color: p.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('Keep it going every morning 🔥',
                      style: TextStyle(
                          fontSize: AppFont.small, color: p.textSecondary)),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: p.surface,
              valueColor: AlwaysStoppedAnimation(p.accent),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            done
                ? 'All milestones reached — amazing!'
                : '${streak.daysToNext} more deliveries to the ${streak.nextMilestone}-day reward',
            style: TextStyle(
                color: p.textSecondary,
                fontSize: AppFont.small,
                fontWeight: FontWeight.w600),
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

  IconData get _icon {
    switch (offer.type) {
      case 'RECHARGE_BONUS':
        return LucideIcons.wallet;
      case 'SIGNUP_TRIAL':
        return LucideIcons.sparkles;
      case 'PREPAID_FREE_DAYS':
        return LucideIcons.calendarCheck;
      default:
        return LucideIcons.tag;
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.brandContainer,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(_icon, color: p.brand, size: 20),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(offer.title,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: AppFont.bodyLg,
                        color: p.textPrimary)),
              ),
              if (offer.code != null) ...[
                const SizedBox(width: AppSpace.sm),
                StatusPill(offer.code!, tone: PillTone.accent),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.sm),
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
