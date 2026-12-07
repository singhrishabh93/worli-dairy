import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/bloc/session_cubit.dart';
import '../../../../app/bloc/theme_cubit.dart';
import '../../../../core/models/auth_user.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/snack.dart';
import '../../../subscriptions/presentation/views/delivery_instruction_row.dart';

/// Account screen — identity, preferences, and sign-out. Pushed from the
/// person icon in the home app bar.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const ProfileView());

  String _phonePretty(String raw) {
    final d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.length == 10) return '${d.substring(0, 5)} ${d.substring(5)}';
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: BlocBuilder<SessionCubit, AuthUser?>(
        builder: (context, user) {
          final isRider = user?.isRider ?? false;
          final name = user?.name.trim().isNotEmpty == true
              ? user!.name
              : (isRider ? 'Delivery partner' : 'Worli customer');
          final initial = name.characters.first.toUpperCase();
          final roleLabel = isRider ? 'Delivery partner' : 'Consumer account';
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return ListView(
            children: [
              ContentContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSpace.sm),
                    // Identity header.
                    Column(
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [p.brand, p.accent],
                            ),
                          ),
                          child: Text(
                            initial,
                            style: AppType.display(
                              size: 38,
                              color: Colors.white,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.md),
                        Text(
                          name,
                          style: AppType.display(
                            size: AppFont.h2,
                            color: p.textPrimary,
                            weight: FontWeight.w700,
                          ),
                        ),
                        if (user != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            '+91 ${_phonePretty(user.phone)}',
                            style: AppType.ui(
                                size: AppFont.body, color: p.textSecondary),
                          ),
                        ],
                        const SizedBox(height: AppSpace.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.md, vertical: 5),
                          decoration: BoxDecoration(
                            color: p.brandContainer,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            roleLabel,
                            style: AppType.ui(
                                size: AppFont.caption,
                                color: p.brand,
                                weight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.xl),

                    // Account details.
                    _SectionLabel('Account'),
                    const SizedBox(height: AppSpace.sm),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _InfoRow(
                            icon: LucideIcons.user,
                            label: 'Name',
                            value: name,
                          ),
                          _divider(p),
                          _InfoRow(
                            icon: LucideIcons.phone,
                            label: 'Mobile',
                            value: user == null
                                ? '—'
                                : '+91 ${_phonePretty(user.phone)}',
                          ),
                          if (user?.referralCode != null) ...[
                            _divider(p),
                            _InfoRow(
                              icon: LucideIcons.ticket,
                              label: 'Referral code',
                              value: user!.referralCode!,
                              onTap: () {
                                Clipboard.setData(
                                    ClipboardData(text: user.referralCode!));
                                context.toastSuccess('Referral code copied');
                              },
                              trailing: Icon(LucideIcons.copy,
                                  size: 16, color: p.textTertiary),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.xl),

                    // Preferences.
                    _SectionLabel('Preferences'),
                    const SizedBox(height: AppSpace.sm),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _InfoRow(
                            icon: isDark ? LucideIcons.moon : LucideIcons.sun,
                            label: 'Dark mode',
                            value: isDark ? 'On' : 'Off',
                            trailing: Switch(
                              value: isDark,
                              onChanged: (_) => context
                                  .read<ThemeCubit>()
                                  .toggle(Theme.of(context).brightness),
                            ),
                          ),
                          if (!isRider) ...[
                            _divider(p),
                            const DeliveryInstructionRow(),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.xl),

                    // Sign out.
                    OutlinedButton.icon(
                      onPressed: () => _confirmSignOut(context),
                      icon: Icon(LucideIcons.logOut, size: 18, color: p.danger),
                      label: Text(
                        'Sign out',
                        style: AppType.ui(
                            size: AppFont.bodyLg,
                            color: p.danger,
                            weight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                        side: BorderSide(color: p.danger.withValues(alpha: 0.4)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.lg),
                    Center(
                      child: Text(
                        'Worli Dairy · v1.0.0',
                        style: AppType.ui(
                            size: AppFont.caption, color: p.textTertiary),
                      ),
                    ),
                    const SizedBox(height: AppSpace.xl),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _divider(AppPalette p) =>
      Divider(height: 1, thickness: 1, color: p.outline, indent: 56);

  Future<void> _confirmSignOut(BuildContext context) async {
    final p = context.palette;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        title: const Text('Sign out?'),
        content: const Text('You can sign back in anytime with your number.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: p.danger),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      // Pop this pushed page back to the root gate first, so signing out
      // reveals the login screen instead of leaving us stranded on Profile.
      Navigator.of(context).popUntil((r) => r.isFirst);
      context.read<SessionCubit>().signOut();
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppType.ui(
        size: AppFont.caption,
        color: context.palette.textTertiary,
        weight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final row = Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg, vertical: AppSpace.md),
      child: Row(
        children: [
          Icon(icon, size: 20, color: p.textSecondary),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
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
          if (trailing != null) trailing!,
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}
