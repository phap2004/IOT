import 'package:doaniot/features/get_started/presentation/pages/get_started_screen.dart';
import 'package:flutter/material.dart';
import 'package:doaniot/core/theme/app_colors.dart';
import 'package:doaniot/features/auth/data/auth_service.dart';
import 'package:doaniot/features/home/presentation/widgets/profile_item.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'My Home',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: SvgPicture.asset(
              "assets/qrscanner.svg",
              width: 24,
              height: 24,
              colorFilter: const ColorFilter.mode(
                AppColors.textPrimary,
                BlendMode.srcIn,
              ),
            ),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Profile
            Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundImage: user?.photoURL != null
                      ? NetworkImage(user!.photoURL!)
                      : const AssetImage('assets/user_placeholder.png')
                            as ImageProvider,
                  backgroundColor: Colors.grey[200],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.displayName ?? 'User Name',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? 'email@example.com',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 32),

            // General Section
            const Text(
              'General',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            ProfileItem(
              icon: Icons.home_outlined,
              title: 'Home Management',
              onTap: () {},
            ),
            const SizedBox(height: 16),
            ProfileItem(
              icon: Icons.mic_none_outlined,
              title: 'Voice Assistants',
              onTap: () {},
            ),
            const SizedBox(height: 16),
            ProfileItem(
              icon: Icons.notifications_none_outlined,
              title: 'Notifications',
              onTap: () {},
            ),
            const SizedBox(height: 16),
            ProfileItem(
              icon: Icons.security_outlined,
              title: 'Account & Security',
              onTap: () {},
            ),
            const SizedBox(height: 16),
            ProfileItem(
              icon: Icons.swap_horiz_outlined,
              title: 'Linked Accounts',
              onTap: () {},
            ),
            const SizedBox(height: 16),
            ProfileItem(
              icon: Icons.visibility_outlined,
              title: 'App Appearance',
              onTap: () {},
            ),
            const SizedBox(height: 16),
            ProfileItem(
              icon: Icons.settings_outlined,
              title: 'Additional Settings',
              onTap: () {},
            ),
            const SizedBox(height: 32),

            // Support Section
            const Text(
              'Support',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            ProfileItem(
              icon: Icons.analytics_outlined,
              title: 'Data & Analytics',
              onTap: () {},
            ),
            const SizedBox(height: 16),
            ProfileItem(
              icon: Icons.help_outline,
              title: 'Help & Support',
              onTap: () {},
            ),
            const SizedBox(height: 32),

            // Logout
            InkWell(
              onTap: () async {
                await authService.signOut();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (context) => const GetStartedScreen(),
                    ),
                    (route) => false,
                  );
                }
              },
              child: const Row(
                children: [
                  Icon(Icons.logout, color: Colors.red),
                  SizedBox(width: 16),
                  Text(
                    'Logout',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
