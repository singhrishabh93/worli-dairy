import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/utils/responsive.dart';
import '../../features/home/presentation/home_view.dart';
import '../../features/offers/presentation/offers_cubit.dart';
import '../../features/offers/presentation/views/offers_view.dart';
import '../../features/subscriptions/presentation/subscriptions_cubit.dart';
import '../../features/subscriptions/presentation/views/calendar_view.dart';
import '../../features/subscriptions/presentation/views/subscriptions_view.dart';
import '../../features/wallet/presentation/wallet_cubit.dart';
import '../../features/wallet/presentation/views/wallet_view.dart';
import '../di/app_di.dart';

class ConsumerShell extends StatefulWidget {
  const ConsumerShell({super.key});
  @override
  State<ConsumerShell> createState() => _ConsumerShellState();
}

class _ConsumerShellState extends State<ConsumerShell> {
  int _index = 0;

  static const _destinations = [
    (LucideIcons.home, 'Home'),
    (LucideIcons.milk, 'Plans'),
    (LucideIcons.calendar, 'Calendar'),
    (LucideIcons.wallet, 'Wallet'),
    (LucideIcons.gift, 'Offers'),
  ];

  @override
  void initState() {
    super.initState();
    // Warm the shared singletons once.
    sl<WalletCubit>().load();
    sl<SubscriptionsCubit>().load();
  }

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget>[
      HomeView(onNavigate: _go),
      const SubscriptionsView(),
      const CalendarView(),
      const WalletView(),
      BlocProvider(create: (_) => sl<OffersCubit>()..load(), child: const OffersView()),
    ];

    final body = MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<WalletCubit>()),
        BlocProvider.value(value: sl<SubscriptionsCubit>()),
      ],
      child: IndexedStack(index: _index, children: tabs),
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
                  NavigationRailDestination(
                      icon: Icon(icon), label: Text(label)),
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
