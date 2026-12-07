import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_type.dart';

/// A field-styled select that opens a themed bottom sheet instead of the
/// Android-native dropdown menu. Keeps the whole app on one visual language.
class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.value,
    required this.items,
    required this.labelOf,
    required this.onChanged,
    this.hint = 'Select',
    this.sheetTitle = 'Choose an option',
  });

  final T? value;
  final List<T> items;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  final String hint;
  final String sheetTitle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => _open(context),
      child: Container(
        height: AppSizes.inputHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: p.outline),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value != null ? labelOf(value as T) : hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.ui(
                  size: AppFont.body,
                  color: value != null ? p.textPrimary : p.textTertiary,
                  weight: FontWeight.w600,
                ),
              ),
            ),
            Icon(LucideIcons.chevronDown, size: 20, color: p.textSecondary),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final p = context.palette;
    final picked = await showModalBottomSheet<T>(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpace.md),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpace.xl, AppSpace.lg, AppSpace.xl, AppSpace.sm),
                child: Text(
                  sheetTitle,
                  style: AppType.display(
                      size: AppFont.title,
                      color: p.textPrimary,
                      weight: FontWeight.w700),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: AppSpace.lg),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final item = items[i];
                    final selected = item == value;
                    return InkWell(
                      onTap: () => Navigator.of(ctx).pop(item),
                      child: Container(
                        color: selected ? p.brandContainer : null,
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.xl, vertical: AppSpace.lg),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                labelOf(item),
                                style: AppType.ui(
                                  size: AppFont.bodyLg,
                                  color: selected ? p.brand : p.textPrimary,
                                  weight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (selected)
                              Icon(LucideIcons.check,
                                  size: 20, color: p.brand),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
    if (picked != null) onChanged(picked);
  }
}
