import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../providers/app_settings_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  String _photoPath = '';
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1080,
      imageQuality: 90,
    );
    if (file == null) return;

    final docsDir = await getApplicationDocumentsDirectory();
    final ext = file.path.split('.').last;
    final target = File('${docsDir.path}/profile_photo.$ext');
    await File(file.path).copy(target.path);
    if (!mounted) return;
    setState(() => _photoPath = target.path);
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty || _photoPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and profile photo are required.')),
      );
      return;
    }
    setState(() => _saving = true);
    await context.read<AppSettingsProvider>().setProfile(
      name: name,
      photoPath: _photoPath,
    );
    if (!mounted) return;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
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
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 18),
                Text('Welcome to SignSpeaks', style: textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Create your profile to continue.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 30),
                GestureDetector(
                  onTap: _pickImage,
                  child: CircleAvatar(
                    radius: 52,
                    backgroundColor: AppColors.blue500.withValues(alpha: 0.15),
                    backgroundImage: _photoPath.isEmpty
                        ? null
                        : FileImage(File(_photoPath)),
                    child: _photoPath.isEmpty
                        ? const Icon(Icons.add_a_photo_rounded, size: 30)
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _pickImage,
                  child: const Text('Add profile photo'),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Your name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: Text(_saving ? 'Saving...' : 'Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
