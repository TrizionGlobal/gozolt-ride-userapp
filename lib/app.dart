import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_constants.dart';
import 'core/providers/theme_provider.dart';
import 'core/router/app_router.dart';
import 'core/services/app_version_service.dart';
import 'core/theme/app_theme.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

class GozoltApp extends ConsumerStatefulWidget {
  const GozoltApp({super.key});

  @override
  ConsumerState<GozoltApp> createState() => _GozoltAppState();
}

class _GozoltAppState extends ConsumerState<GozoltApp>
    with WidgetsBindingObserver {
  DateTime? _lastVersionCheckAt;
  bool _isCheckingVersion = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAppVersionOnResume();
    }
  }

  Future<void> _checkAppVersionOnResume() async {
    if (_isCheckingVersion || !mounted) return;
    final now = DateTime.now();
    if (_lastVersionCheckAt != null &&
        now.difference(_lastVersionCheckAt!) < const Duration(seconds: 60)) {
      return;
    }

    final router = ref.read(routerProvider);
    final currentLocation = router.routeInformationProvider.value.uri.path;
    if (currentLocation == '/splash' || currentLocation == '/force-update') {
      return;
    }

    _isCheckingVersion = true;
    _lastVersionCheckAt = now;
    try {
      final versionService = ref.read(appVersionServiceProvider);
      final config = await versionService.fetchAppVersionConfig();
      if (config == null || !mounted) return;

      if (await versionService.isUpdateRequired(config.minimumVersion)) {
        router.go('/force-update', extra: {
          'iosStoreUrl': config.iosStoreUrl,
          'androidStoreUrl': config.androidStoreUrl,
        });
        return;
      }
    } finally {
      _isCheckingVersion = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      restorationScopeId: 'app',
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          FlutterNativeSplash.remove();
        });

        final isDark = themeMode == ThemeMode.dark || 
            (themeMode == ThemeMode.system && MediaQuery.platformBrightnessOf(context) == Brightness.dark);
        final iconBrightness = isDark ? Brightness.light : Brightness.dark;
        
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            statusBarIconBrightness: iconBrightness,
            systemNavigationBarIconBrightness: iconBrightness,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
