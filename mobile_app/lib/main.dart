import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/app_locale.dart';
import 'features/body_analysis/ui/history_screen.dart';
import 'features/body_analysis/ui/backend_url_settings_dialog.dart';
import 'features/body_analysis/ui/new_analysis_screen.dart';
import 'features/body_analysis/ui/result_screen.dart';
import 'features/body_analysis/ui/analysis_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: NutritionApp()));
}

Future<void> initApp(WidgetRef ref) async {
  await AppLocale.initialize();
  await ref.read(analysisRepositoryProvider).initialize();
}

class NutritionApp extends StatelessWidget {
  const NutritionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Analiză Nutriție',
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
      ),
      builder: (context, child) =>
          AppLocale(child: child ?? const SizedBox.shrink()),
      routerConfig: _router,
    );
  }
}

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    ShellRoute(
      builder: (context, state, child) {
        final location = state.uri.path;
        final index = location.startsWith('/history')
            ? 2
            : location.startsWith('/result')
            ? 1
            : 0;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              AppLocale.text(
                context,
                index == 0
                    ? 'app_new'
                    : index == 1
                    ? 'app_result'
                    : 'app_history',
              ),
            ),
            actions: [
              if (index == 0)
                IconButton(
                  icon: const Icon(Icons.dns_outlined),
                  tooltip: AppLocale.text(context, 'backend_settings'),
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (_) => const BackendUrlSettingsDialog(),
                    );
                  },
                ),
              const _LanguageSelector(),
            ],
          ),
          body: SafeArea(child: child),
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (destination) {
              context.go(
                destination == 0
                    ? '/new'
                    : destination == 1
                    ? '/result'
                    : '/history',
              );
            },
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.add_a_photo_outlined),
                selectedIcon: Icon(Icons.add_a_photo),
                label: AppLocale.text(context, 'nav_analysis'),
              ),
              NavigationDestination(
                icon: Icon(Icons.monitor_heart_outlined),
                selectedIcon: Icon(Icons.monitor_heart),
                label: AppLocale.text(context, 'nav_result'),
              ),
              NavigationDestination(
                icon: Icon(Icons.history_outlined),
                selectedIcon: Icon(Icons.history),
                label: AppLocale.text(context, 'nav_history'),
              ),
            ],
          ),
        );
      },
      routes: [
        GoRoute(
          path: '/new',
          builder: (context, state) => const NewAnalysisScreen(),
        ),
        GoRoute(
          path: '/result',
          builder: (context, state) => const ResultScreen(),
        ),
        GoRoute(
          path: '/history',
          builder: (context, state) => const HistoryScreen(),
        ),
      ],
    ),
  ],
);

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(_finishInitialization());
  }

  Future<void> _finishInitialization() async {
    await Future.wait<void>([
      Future<void>.delayed(const Duration(seconds: 5)),
      initApp(ref),
    ]);
    if (mounted) {
      context.go('/new');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2D2E),
      body: Image.asset(
        'assets/slate_oroboros.png',
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      ),
    );
  }
}

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: AppLocale.text(context, 'language_tooltip'),
      onSelected: (code) async {
        final saved = await AppLocale.setLanguage(code);
        if (!saved && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocale.text(context, 'language_save_failed')),
            ),
          );
        }
      },
      itemBuilder: (context) => AppLocale.languageNames.entries
          .map(
            (entry) => PopupMenuItem<String>(
              value: entry.key,
              child: Text('${entry.key.toUpperCase()} — ${entry.value}'),
            ),
          )
          .toList(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language),
            const SizedBox(width: 4),
            Text(AppLocale.currentCode(context).toUpperCase()),
          ],
        ),
      ),
    );
  }
}
