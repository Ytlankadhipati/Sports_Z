import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../shared/theme/app_theme.dart';
import '../../../home/home_screen.dart';
import '../../../media/presentation/media_gallery_screen.dart';
import '../../../performance/presentation/performance_screen.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';
import '../../../profile/presentation/screens/edit_hub_screen.dart';
import '../../../profile/presentation/screens/my_profile_screen.dart';
import '../../../profile/presentation/screens/sportsz_id_screen.dart';

/// Post-login Athlete App Shell.
/// Tab 0 hosts Srishti's (M2) AthleteHomeScreen as the primary dashboard,
/// paired with M5 (Performance, Media/Upload) and M1 (Profile) tabs.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileControllerProvider.notifier).loadProfile();
    });
  }

  Widget _navItem(int i, IconData icon, String label) {
    final sel = _tab == i;
    final c = sel ? AppColors.gold : AppColors.textSecondary;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _tab = i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: c, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 11,
                color: c,
                fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              height: 2.5,
              width: 24,
              decoration: BoxDecoration(
                color: sel ? AppColors.gold : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.secondaryBackground,
      body: IndexedStack(
        index: _tab,
        children: [
          const AthleteHomeScreen(),
          const PerformanceScreen(),
          const MediaGalleryScreen(),
          MyProfileScreen(
            onViewId: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SportsZIdScreen()),
              );
            },
            onEditProfile: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EditHubScreen()),
              );
              if (mounted) {
                ref.read(profileControllerProvider.notifier).loadProfile();
              }
            },
          ),
        ],
      ),
      bottomNavigationBar: Container(
        height: 64,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.divider, width: 1)),
        ),
        child: Row(
          children: [
            _navItem(0, Icons.home_outlined, 'Home'),
            _navItem(1, Icons.bar_chart, 'Performance'),
            _navItem(2, Icons.upload_outlined, 'Upload'),
            _navItem(3, Icons.person_outline, 'Profile'),
          ],
        ),
      ),
    );
  }
}
