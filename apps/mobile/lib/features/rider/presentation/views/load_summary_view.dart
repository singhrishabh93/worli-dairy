import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_states.dart';
import '../rider_cubit.dart';

/// What the rider must pick up from the hub at shift start.
class LoadSummaryView extends StatelessWidget {
  const LoadSummaryView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('Hub load')),
      body: BlocBuilder<RiderCubit, RiderState>(
        builder: (context, state) {
          if (state.status == RiderStatus.loading && state.load.isEmpty) {
            return const LoadingView();
          }
          if (state.load.isEmpty) {
            return EmptyView(
                icon: LucideIcons.package,
                message: 'Nothing to load for today.');
          }
          final totalUnits = state.load.fold<int>(0, (n, i) => n + i.units);
          return ListView(
            children: [
              ContentContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppCard(
                      child: Row(
                        children: [
                          Icon(LucideIcons.truck, color: p.brand),
                          const SizedBox(width: AppSpace.md),
                          Text('$totalUnits units total',
                              style: TextStyle(
                                  fontSize: AppFont.title,
                                  fontWeight: FontWeight.w800,
                                  color: p.textPrimary)),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.lg),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (int i = 0; i < state.load.length; i++) ...[
                            ListTile(
                              title: Text(state.load[i].product),
                              subtitle: Text(state.load[i].unitLabel),
                              trailing: Text(
                                '${state.load[i].units}',
                                style: TextStyle(
                                    fontSize: AppFont.bodyLg,
                                    fontWeight: FontWeight.w800,
                                    color: p.brand),
                              ),
                            ),
                            if (i != state.load.length - 1) const Divider(height: 1),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
