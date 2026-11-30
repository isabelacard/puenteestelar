import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/network/dio_client.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/cosmic_background.dart';
import 'features/auth/providers/auth_provider.dart';

class PuenteEstelarApp extends ConsumerStatefulWidget {
  const PuenteEstelarApp({super.key});

  @override
  ConsumerState<PuenteEstelarApp> createState() => _PuenteEstelarAppState();
}

class _PuenteEstelarAppState extends ConsumerState<PuenteEstelarApp> {
  late final ValueNotifier<int> _unauthorizedNotifier;

  @override
  void initState() {
    super.initState();
    _unauthorizedNotifier = ref.read(unauthorizedEventProvider);
    _unauthorizedNotifier.addListener(_onUnauthorized);
    Future.microtask(() => ref.read(authProvider.notifier).restoreSession());
  }

  void _onUnauthorized() {
    if (ref.read(authProvider).isAuthenticated) {
      ref.read(authProvider.notifier).handleUnauthorized();
    }
  }

  @override
  void dispose() {
    _unauthorizedNotifier.removeListener(_onUnauthorized);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasCheckedSession = ref.watch(
      authProvider.select((s) => s.hasCheckedSession),
    );

    if (!hasCheckedSession) {
      return MaterialApp(
        title: 'Puente Estelar',
        theme: AppTheme.dark,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        debugShowCheckedModeBanner: false,
        home: const CosmicScaffold(
          body: Center(
            child: CircularProgressIndicator(color: AppColors.brandCyan),
          ),
        ),
      );
    }

    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Puente Estelar',
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
