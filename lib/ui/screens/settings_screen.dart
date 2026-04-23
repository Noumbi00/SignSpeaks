import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../providers/app_settings_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _baseUrl = TextEditingController();
  final _apiKey = TextEditingController();
  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final p = context.read<AppSettingsProvider>();
    _baseUrl.text = p.nlpBaseUrl;
    _apiKey.text = p.nlpApiKey;
  }

  @override
  void dispose() {
    _baseUrl.dispose();
    _apiKey.dispose();
    super.dispose();
  }

  Future<void> _persistFields() async {
    final p = context.read<AppSettingsProvider>();
    await p.setNlpBaseUrl(_baseUrl.text.trim());
    await p.setNlpApiKey(_apiKey.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.backgroundTop,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            await _persistFields();
            if (context.mounted) context.pop();
          },
        ),
        title: const Text('Paramètres'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Langue de l’interface', style: textTheme.titleSmall),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _SelectChip(
                            selected: settings.uiLang == 'fr',
                            label: 'FR Français',
                            selectedColor: AppColors.surfaceVariant,
                            onTap: () => context
                                .read<AppSettingsProvider>()
                                .setUiLang('fr'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SelectChip(
                            selected: settings.uiLang == 'en',
                            label: 'GB English',
                            selectedColor: AppColors.blue500,
                            selectedForeground: Colors.white,
                            onTap: () => context
                                .read<AppSettingsProvider>()
                                .setUiLang('en'),
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Divider(height: 1),
                    ),
                    Text('Langue des signes', style: textTheme.titleSmall),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _SelectChip(
                            selected: settings.signPack == 'lsf',
                            label: '🤚 LSF',
                            selectedColor: AppColors.amber500,
                            selectedForeground: Colors.white,
                            onTap: () => context
                                .read<AppSettingsProvider>()
                                .setSignPack('lsf'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SelectChip(
                            selected: settings.signPack == 'asl',
                            label: '🤚 ASL',
                            selectedColor: AppColors.surfaceVariant,
                            onTap: () => context
                                .read<AppSettingsProvider>()
                                .setSignPack('asl'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'LSF : Langue des Signes Française\nASL : American Sign Language',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Center(
                  child: Text(
                    'Les modifications sont sauvegardées automatiquement',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Advanced NLP'),
                  subtitle: const Text('Optional online optimization'),
                  children: [
                    SwitchListTile(
                      title: const Text('AI Text Optimization (online)'),
                      subtitle: const Text('OFF by default. Sends TEXT only.'),
                      value: settings.onlineNlpEnabled,
                      onChanged: (v) => settings.setOnlineNlpEnabled(v),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                      child: Column(
                        children: [
                          TextField(
                            controller: _baseUrl,
                            decoration: const InputDecoration(
                              labelText: 'Base URL',
                            ),
                            keyboardType: TextInputType.url,
                            autocorrect: false,
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _apiKey,
                            decoration: const InputDecoration(
                              labelText: 'API key',
                            ),
                            obscureText: true,
                            autocorrect: false,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Privacy: only text is sent, never audio.',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () async {
                await _persistFields();
                if (context.mounted) context.pop();
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectChip extends StatelessWidget {
  const _SelectChip({
    required this.selected,
    required this.label,
    required this.selectedColor,
    required this.onTap,
    this.selectedForeground,
  });

  final bool selected;
  final String label;
  final Color selectedColor;
  final Color? selectedForeground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? selectedColor : AppColors.surfaceVariant;
    final fg = selected
        ? (selectedForeground ?? AppColors.textPrimary)
        : AppColors.textPrimary;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(color: fg, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
