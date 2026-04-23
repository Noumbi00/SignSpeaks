import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_router.dart';
import 'core/app_theme.dart';
import 'providers/app_settings_provider.dart';
import 'services/locale_strings_service.dart';
import 'services/nlp_online_service.dart';
import 'services/prefs_service.dart';
import 'services/stt_service.dart';
import 'services/tts_service.dart';

/// Loads persisted settings + i18n before the first real frame.
///
/// Students: keep async startup work here or behind a small loader like below.
class _BootstrapData {
  _BootstrapData({required this.prefs, required this.settings});

  final PrefsService prefs;
  final AppSettingsProvider settings;

  static Future<_BootstrapData> load() async {
    WidgetsFlutterBinding.ensureInitialized();
    final prefs = await PrefsService.create();
    final localeStrings = LocaleStringsService();
    final settings = AppSettingsProvider(prefs, localeStrings);
    await settings.hydrate();
    return _BootstrapData(prefs: prefs, settings: settings);
  }
}

Future<void> main() async {
  runApp(const SignSpeaksApp());
}

/// Root widget: async bootstrap → [MultiProvider] → [MaterialApp.router].
class SignSpeaksApp extends StatefulWidget {
  const SignSpeaksApp({super.key});

  @override
  State<SignSpeaksApp> createState() => _SignSpeaksAppState();
}

class _SignSpeaksAppState extends State<SignSpeaksApp> {
  /// Must be created **once** — otherwise [FutureBuilder] would restart forever.
  late final Future<_BootstrapData> _bootstrap = _BootstrapData.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BootstrapData>(
      future: _bootstrap,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            home: Scaffold(
              body: Center(child: Text('Startup error: ${snapshot.error}')),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const MaterialApp(
            home: Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }

        final data = snapshot.data!;
        return MultiProvider(
          providers: [
            Provider<PrefsService>.value(value: data.prefs),
            ChangeNotifierProvider<AppSettingsProvider>.value(
              value: data.settings,
            ),
            Provider(create: (_) => SttService()),
            Provider(create: (_) => TtsService()),
            Provider(create: (_) => NlpOnlineService()),
          ],
          child: MaterialApp.router(
            title: 'SignSpeaks',
            theme: AppTheme.light(),
            routerConfig: appRouter,
            debugShowCheckedModeBanner: false,
          ),
        );
      },
    );
  }
}
