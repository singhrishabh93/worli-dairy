import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/di/app_di.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/ist_date.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_select_field.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/snack.dart';
import '../../../catalogue/data/catalogue_repository.dart';
import '../../../catalogue/data/product.dart';
import '../subscriptions_cubit.dart';

/// One-time extra delivery for a single date (e.g. guests over the weekend).
/// Mirrors the create sheet. Defaults the date to the day after tomorrow, the
/// earliest date guaranteed editable once the 8 PM cutoff has passed.
class AddonSheet extends StatefulWidget {
  const AddonSheet({super.key});
  @override
  State<AddonSheet> createState() => _AddonSheetState();
}

class _AddonSheetState extends State<AddonSheet> {
  List<Product>? _products;
  String? _loadError;
  Product? _selected;
  int _qty = 1;
  late String _date;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _date = Ist.dateString(Ist.nowIst().add(const Duration(days: 2)));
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

  Future<void> _pickDate() async {
    final earliest = Ist.nowIst().add(const Duration(days: 2));
    final current = Ist.parse(_date);
    final initial = current.isBefore(earliest) ? earliest : current;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: earliest,
      lastDate: earliest.add(const Duration(days: 60)),
    );
    if (picked != null) setState(() => _date = Ist.dateString(picked));
  }

  bool get _canSubmit => _selected != null && _qty >= 1;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _busy = true);
    try {
      await context.read<SubscriptionsCubit>().addAddon(
            productId: _selected!.id,
            quantity: _qty,
            date: _date,
          );
      if (mounted) {
        Navigator.of(context).pop();
        context.toast('Add-on scheduled for ${Ist.pretty(_date)}.');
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
            Text('One-time add-on',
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
                child: AppSelectField<Product>(
                  value: _selected,
                  items: _products!,
                  hint: 'Select a product',
                  sheetTitle: 'Choose a product',
                  labelOf: (pr) =>
                      '${pr.name} · ${Money.compact(pr.pricePaise)}',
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
                label: 'Delivery date',
                child: InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.lg, vertical: 14),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: p.outline),
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.calendar, size: 18, color: p.brand),
                        const SizedBox(width: AppSpace.md),
                        Text(Ist.longDate(_date),
                            style: TextStyle(
                                color: p.textPrimary,
                                fontWeight: FontWeight.w600)),
                        const Spacer(),
                        Icon(LucideIcons.chevronDown,
                            size: 18, color: p.textTertiary),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.xl),
              PrimaryButton(
                label: 'Add to this date',
                busy: _busy,
                onPressed: _canSubmit ? _submit : null,
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                'A one-time extra on top of your subscription for the chosen day.',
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
