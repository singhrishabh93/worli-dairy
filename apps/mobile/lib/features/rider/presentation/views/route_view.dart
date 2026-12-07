import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/bloc/theme_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../profile/presentation/views/profile_view.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/snack.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/rider_models.dart';
import '../rider_cubit.dart';

class RouteView extends StatelessWidget {
  const RouteView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Today’s route'),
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
      body: BlocConsumer<RiderCubit, RiderState>(
        listenWhen: (a, b) => a.flash != b.flash && b.flash != null,
        listener: (context, state) {
          context.toast(state.flash!);
          context.read<RiderCubit>().clearFlash();
        },
        builder: (context, state) {
          if (state.status == RiderStatus.loading && state.stops.isEmpty) {
            return const LoadingView();
          }
          if (state.status == RiderStatus.error && state.stops.isEmpty) {
            return ErrorRetry(
              message: state.error ?? 'Could not load your route.',
              onRetry: () => context.read<RiderCubit>().load(),
            );
          }
          return RefreshIndicator(
            onRefresh: () => context.read<RiderCubit>().load(),
            child: ListView(
              children: [
                ContentContainer(
                  child: Column(
                    children: [
                      _SyncBanner(state: state),
                      _ProgressRow(state: state),
                      const SizedBox(height: AppSpace.md),
                      if (state.stops.isEmpty)
                        EmptyView(
                            icon: LucideIcons.packageCheck,
                            message: 'No stops assigned for today.')
                      else
                        for (final s in state.stops) ...[
                          _StopCard(stop: s),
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

class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.state});
  final RiderState state;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (state.pendingCount == 0 && state.online) return const SizedBox.shrink();

    final offline = !state.online;
    final color = offline ? p.warning : p.brand;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.md),
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(offline ? LucideIcons.cloudOff : LucideIcons.uploadCloud,
              size: 20, color: color),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              offline
                  ? 'Offline — ${state.pendingCount} action(s) saved on device.'
                  : '${state.pendingCount} action(s) waiting to sync.',
              style: TextStyle(color: color, fontSize: AppFont.small, fontWeight: FontWeight.w600),
            ),
          ),
          if (state.syncing)
            const SizedBox(
                height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
          else if (state.pendingCount > 0)
            TextButton(
              onPressed: () => context.read<RiderCubit>().flush(),
              child: const Text('Sync now'),
            ),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.state});
  final RiderState state;
  @override
  Widget build(BuildContext context) {
    Widget stat(String label, int value, PillTone tone) =>
        Expanded(child: _StatBox(label: label, value: value, tone: tone));
    return Row(
      children: [
        stat('Delivered', state.delivered, PillTone.success),
        const SizedBox(width: AppSpace.sm),
        stat('Pending', state.pending, PillTone.warning),
        const SizedBox(width: AppSpace.sm),
        stat('Missed', state.notDelivered, PillTone.danger),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value, required this.tone});
  final String label;
  final int value;
  final PillTone tone;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = switch (tone) {
      PillTone.success => p.success,
      PillTone.warning => p.warning,
      PillTone.danger => p.danger,
      _ => p.brand,
    };
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
      child: Column(
        children: [
          Text('$value',
              style: TextStyle(
                  fontSize: AppFont.h2, fontWeight: FontWeight.w800, color: color)),
          Text(label,
              style: TextStyle(color: p.textSecondary, fontSize: AppFont.caption)),
        ],
      ),
    );
  }
}

/// Turns a raw instruction code like `LEAVE_AT_DOOR` into "Leave at door".
/// Returns null for empty / `NONE` so we show nothing instead of a placeholder.
String? _prettyInstruction(String? raw) {
  if (raw == null) return null;
  final v = raw.trim();
  if (v.isEmpty || v.toUpperCase() == 'NONE') return null;
  final words = v.replaceAll(RegExp(r'[_\-]+'), ' ').toLowerCase().trim();
  if (words.isEmpty) return null;
  return words[0].toUpperCase() + words.substring(1);
}

class _StopCard extends StatelessWidget {
  const _StopCard({required this.stop});
  final RouteStop stop;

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
              CircleAvatar(
                radius: 16,
                backgroundColor: p.brand.withValues(alpha: 0.12),
                child: Text('${stop.sequence}',
                    style: TextStyle(
                        color: p.brand, fontWeight: FontWeight.w700, fontSize: 13)),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stop.customerName,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: AppFont.bodyLg,
                            color: p.textPrimary)),
                    InkWell(
                      onTap: () => _openMaps(
                          [stop.addressLine, if (stop.area != null) stop.area]
                              .join(', ')),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(LucideIcons.mapPin, size: 13, color: p.brand),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              [stop.addressLine, if (stop.area != null) stop.area]
                                  .join(', '),
                              style: TextStyle(
                                  color: p.brand,
                                  fontSize: AppFont.small,
                                  decoration: TextDecoration.underline),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _statusPill(context),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          ...stop.items.map((i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(LucideIcons.milk, size: 14, color: p.textTertiary),
                    const SizedBox(width: 6),
                    Text('${i.quantity}× ${i.product}',
                        style: TextStyle(color: p.textPrimary, fontSize: AppFont.small)),
                    if (i.isAddon) ...[
                      const SizedBox(width: 6),
                      const StatusPill('add-on', tone: PillTone.accent),
                    ],
                  ],
                ),
              )),
          if (_prettyInstruction(stop.deliveryInstruction) != null) ...[
            const SizedBox(height: AppSpace.sm),
            Row(
              children: [
                Icon(LucideIcons.info, size: 14, color: p.textTertiary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(_prettyInstruction(stop.deliveryInstruction)!,
                      style: TextStyle(
                          color: p.textSecondary,
                          fontSize: AppFont.small,
                          fontStyle: FontStyle.italic)),
                ),
              ],
            ),
          ],
          if (stop.isPending) ...[
            const Divider(height: AppSpace.xl),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        context.read<RiderCubit>().mark(stop, delivered: true),
                    icon: const Icon(LucideIcons.check, size: 18),
                    label: const Text('Delivered'),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                IconButton.filledTonal(
                  onPressed: () => _callCustomer(stop.phone),
                  icon: const Icon(LucideIcons.phone, size: 18),
                ),
                const SizedBox(width: AppSpace.xs),
                OutlinedButton(
                  onPressed: () => _notDelivered(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.danger,
                    side: BorderSide(color: p.danger.withValues(alpha: 0.4)),
                    minimumSize: const Size(64, 48),
                  ),
                  child: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusPill(BuildContext context) {
    if (stop.isDelivered) {
      return StatusPill(stop.pendingSync ? 'Delivered •' : 'Delivered',
          tone: PillTone.success, icon: LucideIcons.check);
    }
    if (stop.isNotDelivered) {
      return StatusPill('Not delivered', tone: PillTone.danger);
    }
    return const StatusPill('Pending', tone: PillTone.warning);
  }

  Future<void> _callCustomer(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _openMaps(String address) async {
    final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _notDelivered(BuildContext context) async {
    final cubit = context.read<RiderCubit>();
    final reason = await showModalBottomSheet<NotDeliveredReason>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => const _ReasonSheet(),
    );
    if (reason != null) {
      cubit.mark(stop, delivered: false, reason: reason);
    }
  }
}

class _ReasonSheet extends StatelessWidget {
  const _ReasonSheet();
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
          Text('Why not delivered?',
              style: TextStyle(
                  fontSize: AppFont.title,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary)),
          const SizedBox(height: AppSpace.md),
          for (final r in NotDeliveredReason.values)
            ListTile(
              title: Text(r.label),
              trailing: const Icon(LucideIcons.chevronRight),
              onTap: () => Navigator.of(context).pop(r),
            ),
        ],
      ),
    );
  }
}
