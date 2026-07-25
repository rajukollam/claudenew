import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../models/user_profile_model.dart';
import '../../services/auth_service.dart';
import '../../services/profile_service.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  ProfileScreen({super.key});

  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('User not logged in')));

    return Scaffold(
      body: FutureBuilder<UserProfileModel?>(
        future: _profileService.getProfile(user.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError || snapshot.data == null) return const Center(child: Text('Profile not found'));
          final profile = snapshot.data!;
          final name = profile.fullName.isEmpty ? 'No name yet' : profile.fullName;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  IconButton.filledTonal(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded)),
                  const SizedBox(width: 14),
                  Text('Profile', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 34),
                Center(child: _ProfileAvatar(name: name, photoUrl: profile.photoUrl)),
                const SizedBox(height: 20),
                Text(name, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(user.email ?? '', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
                if (profile.bio.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(profile.bio, textAlign: TextAlign.center, style: const TextStyle(height: 1.45, color: AppColors.textSecondary)),
                ],
                const SizedBox(height: 32),
                _InfoCard(
                  icon: Icons.key_rounded,
                  title: 'Your invite code',
                  child: Row(children: [
                    Expanded(child: SelectableText(profile.inviteCode.isEmpty ? 'N/A' : profile.inviteCode, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 2, color: AppColors.textPrimary))),
                    IconButton.filledTonal(
                      tooltip: 'Copy invite code', icon: const Icon(Icons.copy_rounded),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: profile.inviteCode));
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invite code copied')));
                      },
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                  icon: const Icon(Icons.edit_rounded), label: const Text('Edit profile'),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.name, required this.photoUrl});
  final String name;
  final String photoUrl;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [AppColors.primary, AppColors.heart])),
    child: CircleAvatar(
      radius: 62, backgroundColor: AppColors.surfaceLight,
      backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
      child: photoUrl.isEmpty ? Text(name[0].toUpperCase(), style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w700)) : null,
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.title, required this.child});
  final IconData icon;
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon, color: AppColors.primary), const SizedBox(width: 10), Text(title, style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600))]),
      const SizedBox(height: 14), child,
    ]),
  );
}
