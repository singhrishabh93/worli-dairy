import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../app/bloc/theme_cubit.dart';
import '../../../app/di/app_di.dart';
import '../../../core/services/session_manager.dart';
import '../../profile/presentation/views/profile_view.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../subscriptions/presentation/subscriptions_cubit.dart';
import '../../wallet/presentation/wallet_cubit.dart';

/// Consumer dashboard. `onNavigate` switches the shell's tab.
class HomeView extends StatelessWidget {
  const HomeView({super.key, required this.onNavigate});
  final void Function(int tabIndex) onNavigate;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = sl<SessionManager>().user?.name ?? 'there';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Worli Dairy'),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            icon: Icon(isDark ? LucideIcons.sun : LucideIcons.moon),
            onPressed: () =>
                context.read<ThemeCubit>().toggle(Theme.of(context).brightness),
          ),
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(LucideIcons.user),
            onPressed: () => Navigator.of(context).push(ProfileView.route()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // Capture cubits before awaiting so we don't touch context across
          // the async gap.
          final wallet = context.read<WalletCubit>();
          final subs = context.read<SubscriptionsCubit>();
          await wallet.load();
          await subs.load();
        },
        child: ListView(
          children: [
            ContentContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Good morning,',
                      style: TextStyle(color: p.textSecondary, fontSize: AppFont.body)),
                  Text(
                    name,
                    style: TextStyle(
                        fontSize: AppFont.h1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: p.textPrimary),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  _WalletTile(onTap: () => onNavigate(3)),
                  const SizedBox(height: AppSpace.lg),
                  const _PlanSummary(),
                  const SizedBox(height: AppSpace.xl),
                  Text('Quick actions',
                      style: TextStyle(
                          fontSize: AppFont.bodyLg,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary)),
                  const SizedBox(height: AppSpace.md),
                  _QuickActions(onNavigate: onNavigate),
                  const SizedBox(height: AppSpace.xl),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletTile extends StatelessWidget {
  const _WalletTile({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return BlocBuilder<WalletCubit, WalletState>(
      builder: (context, state) {
        final balance = state.summary?.balancePaise;
        final low = state.summary?.lowBalance ?? false;
        return AppCard(
          onTap: onTap,
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: p.brand.withValues(alpha: 0.12),
                child: Icon(LucideIcons.wallet, color: p.brand),
              ),
              const SizedBox(width: AppSpace.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Wallet balance',
                      style: TextStyle(color: p.textSecondary, fontSize: AppFont.small)),
                  Text(
                    balance == null ? '—' : Money.fromPaise(balance),
                    style: TextStyle(
                        fontSize: AppFont.h2,
                        fontWeight: FontWeight.w800,
                        color: (balance ?? 0) < 0 ? p.danger : p.textPrimary),
                  ),
                ],
              ),
              const Spacer(),
              if (low)
                Icon(LucideIcons.alertTriangle, color: p.warning, size: 20)
              else
                Icon(LucideIcons.chevronRight, color: p.textTertiary),
            ],
          ),
        );
      },
    );
  }
}

class _PlanSummary extends StatelessWidget {
  const _PlanSummary();
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return BlocBuilder<SubscriptionsCubit, SubscriptionsState>(
      builder: (context, state) {
        final active = state.items.where((s) => s.isActive).toList();
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.milk, color: p.brand, size: 20),
                  const SizedBox(width: AppSpace.sm),
                  Text('Your plan',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: AppFont.bodyLg,
                          color: p.textPrimary)),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              if (active.isEmpty)
                Text('No active subscriptions yet.',
                    style: TextStyle(color: p.textSecondary))
              else
                for (final s in active.take(3))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Text('${s.quantity}×',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, color: p.brand)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(s.product.name,
                                style: TextStyle(color: p.textPrimary))),
                        Text(s.frequencyLabel,
                            style: TextStyle(
                                color: p.textTertiary, fontSize: AppFont.small)),
                      ],
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onNavigate});
  final void Function(int) onNavigate;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = <(IconData, String, String, Color, int)>[
      (LucideIcons.milk, 'Subscriptions', 'Manage your plan', p.brand, 1),
      (LucideIcons.calendarDays, 'Calendar', 'See deliveries', p.accent, 2),
      (LucideIcons.wallet, 'Wallet', 'Balance & recharge', p.success, 3),
      (LucideIcons.gift, 'Offers', 'Rewards & streaks', p.danger, 4),
    ];
    return GridView.count(
      crossAxisCount: context.gridColumns(phone: 2, tablet: 4),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpace.md,
      crossAxisSpacing: AppSpace.md,
      childAspectRatio: 1.45,
      children: [
        for (final (icon, label, sub, color, tab) in items)
          _ActionTile(
            icon: icon,
            label: label,
            subtitle: sub,
            color: color,
            onTap: () => onNavigate(tab),
          ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const Spacer(),
          Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: AppFont.body,
                  color: p.textPrimary)),
          const SizedBox(height: 2),
          Text(subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: AppFont.caption, color: p.textTertiary)),
        ],
      ),
    );
  }
}
