import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../../app/di/app_di.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/services/session_manager.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/snack.dart';
import '../../data/wallet_models.dart';
import '../../data/wallet_repository.dart';
import '../wallet_cubit.dart';

/// Wallet top-up. Order is created on the server; Razorpay Checkout runs in
/// test mode; the signature is verified on the server before crediting.
class RechargeSheet extends StatefulWidget {
  const RechargeSheet({super.key});
  @override
  State<RechargeSheet> createState() => _RechargeSheetState();
}

class _RechargeSheetState extends State<RechargeSheet> {
  static const _presets = [20000, 50000, 100000, 200000]; // paise

  final _repo = sl<WalletRepository>();
  late final Razorpay _razorpay;
  int _amountPaise = 50000;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess)
      ..on(Razorpay.EVENT_PAYMENT_ERROR, _onError)
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternal);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      final RechargeOrder order = await _repo.createOrder(_amountPaise);
      final phone = sl<SessionManager>().user?.phone ?? '';
      _razorpay.open({
        'key': order.keyId,
        'amount': order.amountPaise,
        'order_id': order.orderId,
        'currency': order.currency,
        'name': 'Worli Dairy',
        'description': order.bonusPaise > 0
            ? 'Recharge (+${Money.compact(order.bonusPaise)} bonus)'
            : 'Wallet recharge',
        'prefill': {'contact': phone},
        'theme': {'color': '#0A6CD6'},
      });
    } on Failure catch (f) {
      if (mounted) {
        setState(() => _busy = false);
        context.toast(f.message, danger: true);
      }
    }
  }

  Future<void> _onSuccess(PaymentSuccessResponse r) async {
    try {
      await _repo.verify(
        orderId: r.orderId ?? '',
        paymentId: r.paymentId ?? '',
        signature: r.signature ?? '',
      );
      if (!mounted) return;
      await context.read<WalletCubit>().refresh();
      if (mounted) {
        Navigator.of(context).pop();
        context.toast('Wallet recharged successfully');
      }
    } on Failure catch (f) {
      if (mounted) {
        setState(() => _busy = false);
        context.toast(f.message, danger: true);
      }
    }
  }

  void _onError(PaymentFailureResponse r) {
    if (!mounted) return;
    setState(() => _busy = false);
    context.toast(r.message ?? 'Payment cancelled', danger: true);
  }

  void _onExternal(ExternalWalletResponse r) {
    if (!mounted) return;
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(
          AppSpace.xl, AppSpace.lg, AppSpace.xl, AppSpace.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: p.outline, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Text('Add money',
              style: TextStyle(
                  fontSize: AppFont.title,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary)),
          const SizedBox(height: AppSpace.xl),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              for (final amt in _presets)
                ChoiceChip(
                  label: Text(Money.compact(amt)),
                  selected: _amountPaise == amt,
                  onSelected: (_) => setState(() => _amountPaise = amt),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          PrimaryButton(
            label: 'Pay ${Money.compact(_amountPaise)}',
            busy: _busy,
            onPressed: _start,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Razorpay test mode — use any test card. No real money moves.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textTertiary, fontSize: AppFont.small),
          ),
        ],
      ),
    );
  }
}
