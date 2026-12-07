import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/config/app_config.dart';
import '../core/models/auth_user.dart';
import '../core/services/session_manager.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/presentation/views/login_view.dart';
import '../features/splash/presentation/splash_view.dart';
import 'bloc/session_cubit.dart';
import 'bloc/theme_cubit.dart';
import 'di/app_di.dart';
import 'shell/consumer_shell.dart';
import 'shell/rider_shell.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(create: (_) => sl<ThemeCubit>()),
        BlocProvider<SessionCubit>(
          create: (_) => SessionCubit(sl<SessionManager>()),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            title: AppConfig.instance.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            home: const _RootGate(),
          );
        },
      ),
    );
  }
}

/// Shows the splash for a short beat on cold start, then routes by auth + role.
class _RootGate extends StatefulWidget {
  const _RootGate();
  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_splashDone) return const SplashView();

    return BlocBuilder<SessionCubit, AuthUser?>(
      builder: (context, user) {
        if (user == null) return const LoginView();
        if (user.isRider) return const RiderShell();
        return const ConsumerShell();
      },
    );
  }
}
