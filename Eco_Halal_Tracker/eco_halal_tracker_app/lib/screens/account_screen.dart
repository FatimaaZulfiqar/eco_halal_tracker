import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/health_profile.dart';
import '../services/app_data_controller.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'app_content.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({
    super.key,
    required this.user,
    required this.controller,
    this.profileName,
  });

  final User? user;
  final AppDataController controller;
  final String? profileName;

  @override
  Widget build(BuildContext context) {
    final name = profileName ??
        (user?.displayName?.trim().isNotEmpty == true
            ? user!.displayName!.trim()
            : 'Eco-Halal user');
    final email = user?.email ?? 'Demo preview';

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        title: const Text(
          'Account',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final requirements = controller.requirements;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _ProfileHeader(name: name, email: email),
              if (user case final signedIn?)
                AccountTools(key: ValueKey(signedIn.uid), uid: signedIn.uid),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.monitor_heart_outlined,
                              color: AppColors.blue),
                          SizedBox(width: 10),
                          Text(
                            'Health preferences',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Select only the considerations that apply to you. They personalize scan recommendations and reports.',
                        style: TextStyle(color: Colors.black54),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Diabetes'),
                        subtitle: const Text('Prioritize lower-sugar products'),
                        value: requirements.hasDiabetes,
                        onChanged: controller.isSaving
                            ? null
                            : (value) => _update(
                                  requirements.copyWith(hasDiabetes: value),
                                ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('High cholesterol'),
                        subtitle: const Text(
                          'Prioritize products with less saturated fat',
                        ),
                        value: requirements.hasHighCholesterol,
                        onChanged: controller.isSaving
                            ? null
                            : (value) => _update(
                                  requirements.copyWith(
                                    hasHighCholesterol: value,
                                  ),
                                ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Weight management'),
                        subtitle: const Text(
                          'Compare energy density and total fat',
                        ),
                        value: requirements.managingWeight,
                        onChanged: controller.isSaving
                            ? null
                            : (value) => _update(
                                  requirements.copyWith(
                                    managingWeight: value,
                                  ),
                                ),
                      ),
                      if (controller.isSaving) const LinearProgressIndicator(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'These preferences provide label-based guidance only. They do not diagnose a condition or replace advice from a qualified health professional.',
                style: TextStyle(color: Colors.white60, height: 1.35),
              ),
              if (controller.notice != null) ...[
                const SizedBox(height: 12),
                Text(
                  controller.notice!,
                  style: const TextStyle(color: AppColors.warning),
                ),
              ],
              const SizedBox(height: 18),
              if (user != null)
                FilledButton.icon(
                  onPressed: () => AuthService().signOut(),
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out'),
                )
              else
                const Text(
                  'Demo mode keeps preferences and consumption history only while the app is running.',
                  style: TextStyle(color: Colors.white70),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _update(UserHealthRequirements requirements) {
    return controller.updateRequirements(requirements);
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.name, required this.email});

  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.blueDark,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.blue.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: AppColors.green,
            child: Text(
              name.characters.first.toUpperCase(),
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(email, style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
