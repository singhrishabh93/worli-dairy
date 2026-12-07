import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/ist_date.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/wallet_models.dart';
import '../wallet_cubit.dart';
import 'recharge_sheet.dart';

class WalletView extends StatelessWidget {
  const WalletView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wallet')),
      body: BlocBuilder<WalletCubit, WalletState>(
        builder: (context, state) {
          if (state.status == WalletStatus.loading && state.summary == null) {
            return const LoadingView();
          }
          if (state.status == WalletStatus.error && state.summary == null) {
            return ErrorRetry(
              message: state.error ?? 'Could not load wallet.',
              onRetry: () => context.read<WalletCubit>().load(),
            );
          }
          final s = state.summary!;
          return RefreshIndicator(
            onRefresh: () => context.read<WalletCubit>().load(),
            child: ListView(
              children: [
                ContentContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BalanceCard(summary: s),
                      const SizedBox(height: AppSpace.lg),
                      PrimaryButton(
                        label: 'Add money',
                        icon: LucideIcons.plus,
                        onPressed: () => _openRecharge(context),
                      ),
                      const SizedBox(height: AppSpace.xl),
                      Text('Recent activity',
                          style: TextStyle(
                              fontSize: AppFont.bodyLg,
                              fontWeight: FontWeight.w700,
                              color: context.palette.textPrimary)),
                      const SizedBox(height: AppSpace.sm),
                      if (s.transactions.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpace.xl),
                          child: EmptyView(
                              icon: LucideIcons.receipt,
                              message: 'No transactions yet.'),
                        )
                      else
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (int i = 0; i < s.transactions.length; i++) ...[
                                _TxnRow(s.transactions[i]),
                                if (i != s.transactions.length - 1)
                                  const Divider(height: 1),
                              ],
                            ],
                          ),
                        ),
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

  void _openRecharge(BuildContext context) {
    final cubit = context.read<WalletCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          BlocProvider.value(value: cubit, child: const RechargeSheet()),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.summary});
  final WalletSummary summary;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Balance',
              style: TextStyle(color: p.textSecondary, fontSize: AppFont.body)),
          const SizedBox(height: AppSpace.xs),
          Text(
            Money.fromPaise(summary.balancePaise),
            style: TextStyle(
              fontSize: AppFont.display,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              color: summary.balancePaise < 0 ? p.danger : p.textPrimary,
            ),
          ),
          if (summary.daysCovered != null) ...[
            const SizedBox(height: AppSpace.xs),
            Text(
              'Covers about ${summary.daysCovered} day(s) of deliveries',
              style: TextStyle(color: p.textTertiary, fontSize: AppFont.small),
            ),
          ],
          if (summary.lowBalance) ...[
            const SizedBox(height: AppSpace.md),
            Container(
              padding: const EdgeInsets.all(AppSpace.md),
              decoration: BoxDecoration(
                color: p.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.alertTriangle, size: 18, color: p.warning),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      'Low balance — top up to avoid a missed delivery.',
                      style: TextStyle(color: p.warning, fontSize: AppFont.small),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TxnRow extends StatelessWidget {
  const _TxnRow(this.txn);
  final WalletTxn txn;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final credit = txn.isCredit;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: (credit ? p.success : p.textSecondary).withValues(alpha: 0.12),
        child: Icon(
          credit ? LucideIcons.arrowDownLeft : LucideIcons.arrowUpRight,
          color: credit ? p.success : p.textSecondary,
          size: 18,
        ),
      ),
      title: Text(txn.note ?? txn.typeLabel,
          maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(Ist.pretty(Ist.dateString(txn.createdAt.toUtc().add(
          const Duration(hours: 5, minutes: 30))))),
      trailing: Text(
        Money.fromPaise(txn.amountPaise),
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: credit ? p.success : p.textPrimary,
        ),
      ),
    );
  }
}
