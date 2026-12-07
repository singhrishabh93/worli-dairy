import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/di/app_di.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/snack.dart';
import '../../../catalogue/data/catalogue_repository.dart';
import '../../../catalogue/data/product.dart';
import '../subscriptions_cubit.dart';

class CreateSubscriptionSheet extends StatefulWidget {
  const CreateSubscriptionSheet({super.key});
  @override
  State<CreateSubscriptionSheet> createState() => _CreateSubscriptionSheetState();
}

class _CreateSubscriptionSheetState extends State<CreateSubscriptionSheet> {
  static const _weekLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  List<Product>? _products;
  String? _loadError;
  Product? _selected;
  int _qty = 1;
  String _frequency = 'DAILY';
  final Set<int> _weekdays = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final items = await sl<CatalogueRepository>().getProducts();
      setState(() {
        _products = items;
        _selected = items.isNotEmpty ? items.first : null;
      });
    } catch (e) {
      setState(() => _loadError = e.toString());
    }
  }

  bool get _canSubmit =>
      _selected != null &&
      _qty >= 1 &&
      (_frequency != 'WEEKLY' || _weekdays.isNotEmpty);

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _busy = true);
    try {
      final msg = await context.read<SubscriptionsCubit>().create(
            productId: _selected!.id,
            quantity: _qty,
            frequency: _frequency,
            weekdays: _frequency == 'WEEKLY' ? _weekdays.toList() : null,
          );
      if (mounted) {
        Navigator.of(context).pop();
        context.toast(msg);
      }
    } on Failure catch (f) {
      if (mounted) {
        setState(() => _busy = false);
        context.toast(f.message, danger: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: AppSpace.xl,
        right: AppSpace.xl,
        top: AppSpace.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpace.xl,
      ),
      child: SingleChildScrollView(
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
            Text('New subscription',
                style: TextStyle(
                    fontSize: AppFont.title,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary)),
            const SizedBox(height: AppSpace.xl),
            if (_loadError != null)
              Text(_loadError!, style: TextStyle(color: p.danger))
            else if (_products == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              LabeledField(
                label: 'Product',
                child: DropdownButtonFormField<Product>(
                  value: _selected,
                  isExpanded: true,
                  items: [
                    for (final pr in _products!)
                      DropdownMenuItem(
                        value: pr,
                        child: Text('${pr.name} · ${Money.compact(pr.pricePaise)}'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _selected = v),
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              LabeledField(
                label: 'Quantity',
                child: Row(
                  children: [
                    _StepBtn(
                        icon: LucideIcons.minus,
                        onTap: _qty > 1 ? () => setState(() => _qty--) : null),
                    Expanded(
                      child: Center(
                        child: Text('$_qty',
                            style: TextStyle(
                                fontSize: AppFont.h2,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary)),
                      ),
                    ),
                    _StepBtn(
                        icon: LucideIcons.plus,
                        onTap: () => setState(() => _qty++)),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              LabeledField(
                label: 'Frequency',
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'DAILY', label: Text('Daily')),
                    ButtonSegment(value: 'ALTERNATE_DAYS', label: Text('Alt')),
                    ButtonSegment(value: 'WEEKLY', label: Text('Weekly')),
                  ],
                  selected: {_frequency},
                  onSelectionChanged: (s) => setState(() => _frequency = s.first),
                ),
              ),
              if (_frequency == 'WEEKLY') ...[
                const SizedBox(height: AppSpace.lg),
                LabeledField(
                  label: 'Days of week',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (int i = 0; i < 7; i++)
                        _DayChip(
                          label: _weekLabels[i],
                          selected: _weekdays.contains(i),
                          onTap: () => setState(() {
                            _weekdays.contains(i)
                                ? _weekdays.remove(i)
                                : _weekdays.add(i);
                          }),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpace.xl),
              PrimaryButton(
                label: 'Create subscription',
                busy: _busy,
                onPressed: _canSubmit ? _submit : null,
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                'Takes effect from tomorrow (or the day after if it’s past the 8 PM cutoff).',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.textTertiary, fontSize: AppFont.small),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surfaceMuted,
      shape: const CircleBorder(),
      child: IconButton(onPressed: onTap, icon: Icon(icon, size: 20)),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.brand : p.surface,
          shape: BoxShape.circle,
          border: Border.all(color: selected ? p.brand : p.outline),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? p.onBrand : p.textSecondary,
                fontWeight: FontWeight.w700)),
      ),
    );
  }
}
