import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/di/app_di.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/snack.dart';
import '../../data/subscriptions_repository.dart';

/// Standing delivery instruction for the rider (CAL-2). Loads the current value,
/// opens a picker, and PATCHes the choice. Shows on the consumer profile only.
class DeliveryInstructionRow extends StatefulWidget {
  const DeliveryInstructionRow({super.key});
  @override
  State<DeliveryInstructionRow> createState() => _DeliveryInstructionRowState();
}

const _instructionLabels = <String, String>{
  'RING_BELL': 'Ring the bell',
  'LEAVE_AT_DOOR': 'Leave at the door',
  'HANG_ON_GATE': 'Hang on the gate',
  'NONE': 'No preference',
};

class _DeliveryInstructionRowState extends State<DeliveryInstructionRow> {
  String? _current;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final v = await sl<SubscriptionsRepository>().getInstruction();
      if (mounted) setState(() => _current = v);
    } catch (_) {
      if (mounted) setState(() => _current = 'NONE');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pick() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _InstructionPicker(current: _current ?? 'NONE'),
    );
    if (chosen == null || chosen == _current) return;
    final previous = _current;
    setState(() => _current = chosen);
    try {
      final saved = await sl<SubscriptionsRepository>().setInstruction(chosen);
      if (mounted) {
        setState(() => _current = saved);
        context.toastSuccess('Delivery instruction updated');
      }
    } on Failure catch (f) {
      if (mounted) {
        setState(() => _current = previous);
        context.toast(f.message, danger: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final value = _loading
        ? '…'
        : (_instructionLabels[_current] ?? 'No preference');
    return InkWell(
      onTap: _loading ? null : _pick,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg, vertical: AppSpace.md),
        child: Row(
          children: [
            Icon(LucideIcons.bell, size: 20, color: p.textSecondary),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Delivery instruction',
                      style: AppType.ui(
                          size: AppFont.caption, color: p.textTertiary)),
                  const SizedBox(height: 1),
                  Text(value,
                      style: AppType.ui(
                          size: AppFont.body,
                          color: p.textPrimary,
                          weight: FontWeight.w600)),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 18, color: p.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _InstructionPicker extends StatelessWidget {
  const _InstructionPicker({required this.current});
  final String current;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(
          AppSpace.xl, AppSpace.lg, AppSpace.xl, AppSpace.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Text('Delivery instruction',
              style: TextStyle(
                  fontSize: AppFont.title,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary)),
          const SizedBox(height: AppSpace.lg),
          for (final e in _instructionLabels.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => Navigator.of(context).pop(e.key),
              title: Text(e.value,
                  style: AppType.ui(
                      size: AppFont.bodyLg, color: p.textPrimary)),
              trailing: e.key == current
                  ? Icon(LucideIcons.check, color: p.brand)
                  : null,
            ),
        ],
      ),
    );
  }
}
