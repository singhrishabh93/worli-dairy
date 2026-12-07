import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/utils/responsive.dart';
import '../../features/rider/presentation/rider_cubit.dart';
import '../../features/rider/presentation/views/load_summary_view.dart';
import '../../features/rider/presentation/views/route_view.dart';
import '../di/app_di.dart';

class RiderShell extends StatefulWidget {
  const RiderShell({super.key});
  @override
  State<RiderShell> createState() => _RiderShellState();
}

class _RiderShellState extends State<RiderShell> {
  int _index = 0;

  static const _destinations = [
    (LucideIcons.listChecks, 'Route'),
    (LucideIcons.package, 'Hub load'),
  ];

  @override
  void initState() {
    super.initState();
    sl<RiderCubit>().load();
  }

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final body = BlocProvider.value(
      value: sl<RiderCubit>(),
      child: IndexedStack(
        index: _index,
        children: const [RouteView(), LoadSummaryView()],
      ),
    );

    if (context.isTablet) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _go,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final (icon, label) in _destinations)
                  NavigationRailDestination(icon: Icon(icon), label: Text(label)),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        destinations: [
          for (final (icon, label) in _destinations)
            NavigationDestination(icon: Icon(icon), label: label),
        ],
      ),
    );
  }
}
