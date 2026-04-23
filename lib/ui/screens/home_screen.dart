import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../providers/app_settings_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Material(
                    color: AppColors.surface,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: IconButton(
                      onPressed: () => context.push('/settings'),
                      icon: const Icon(Icons.settings_outlined),
                    ),
                  ),
                ),
                const Spacer(),
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.blue500,
                  child: CircleAvatar(
                    radius: 40,
                    backgroundImage: settings.profilePhotoPath.isNotEmpty
                        ? FileImage(File(settings.profilePhotoPath))
                        : null,
                    child: settings.profilePhotoPath.isEmpty
                        ? const Icon(Icons.person, size: 34)
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Bonjour, ${settings.profileName.isEmpty ? 'Marie' : settings.profileName}!',
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text('Que souhaitez-vous faire ?', style: textTheme.bodyMedium),
                const SizedBox(height: 24),
                _ActionCard(
                  title: 'Écouter',
                  color: AppColors.amber500,
                  icon: Icons.hearing_rounded,
                  onTap: () => context.push('/hearing'),
                ),
                const SizedBox(height: 14),
                _ActionCard(
                  title: 'Parler',
                  color: AppColors.blue500,
                  icon: Icons.record_voice_over_rounded,
                  onTap: () => context.push('/signing'),
                ),
                const Spacer(flex: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Ink(
          width: double.infinity,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadowSoft,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Column(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 34,
                    color: color == AppColors.amber500
                        ? AppColors.amber600
                        : AppColors.blue600,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.surface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
