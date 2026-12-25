import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/firebase_options.dart';
import 'core/navigation/navigator_key.dart';
import 'features/account/presentation/screens/account_screen.dart';
import 'features/achievements/presentation/achievements_screen.dart';
import 'features/applications/presentation/applications_screen.dart';
import 'features/auth/presentation/controllers/auth_controller.dart';
import 'features/auth/presentation/screens/session_expired_screen.dart';
import 'features/auth/presentation/screens/splash_screen.dart';
import 'features/b1/dashboard/screens/coach_dashboard_screen.dart';
import 'features/documents/presentation/documents_screen.dart';
import 'features/events/presentation/screens/events_screen.dart';
import 'features/explore/presentation/coaches_list_screen.dart';
import 'features/explore/presentation/explore_search_screen.dart';
import 'features/explore/presentation/recruiters_list_screen.dart';
import 'features/home/routes.dart';
import 'features/m4_common/m4_hub_screen.dart';
import 'features/media/presentation/media_gallery_screen.dart';
import 'features/messages/presentation/screens/conversations_screen.dart';
import 'features/notifications/routes.dart';
import 'features/opportunities/presentation/screens/opportunities_screen.dart';
import 'features/performance/presentation/performance_screen.dart';
import 'features/profile/presentation/screens/athlete_viewer_screen.dart';
import 'features/profile/presentation/screens/sportsz_id_screen.dart';
import 'features/recognition/presentation/recognition_screen.dart';
import 'features/saved/presentation/screens/saved_screen.dart';
import 'features/settings/routes.dart';
import 'features/verification/presentation/verification_screen.dart';
import 'shared/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<void>>(unauthorizedEventsProvider, (_, next) {
      if (next is AsyncData) {
        rootNavigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const SessionExpiredScreen(
              reason: 'Your session has expired. Please sign in again.',
            ),
          ),
          (route) => false,
        );
      }
    });

    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: 'SportsZ',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      routes: {
        ...homeRoutes,
        ...notificationsRoutes,
        ...settingsRoutes,
        '/performance': (ctx) => PerformanceScreen(
          openAddOnStart:
              ModalRoute.of(ctx)?.settings.arguments == '/performance/new',
        ),
        '/achievements': (ctx) => AchievementsScreen(
          openAddOnStart:
              ModalRoute.of(ctx)?.settings.arguments == '/achievements/new',
        ),
        '/media': (ctx) => MediaGalleryScreen(
          openAddOnStart:
              ModalRoute.of(ctx)?.settings.arguments == '/media/upload',
        ),
        '/documents': (_) => const DocumentsScreen(),
        '/verification': (_) => const VerificationScreen(),
        '/sportsz-id': (_) => const SportsZIdScreen(),
        '/athletes/view': (ctx) {
          final id = ModalRoute.of(ctx)?.settings.arguments?.toString() ?? '';
          return AthleteViewerScreen(sportszId: id);
        },
        '/coach-links': (_) => const M4HubScreen(),
        '/connections': (_) => const M4HubScreen(),
        '/messages': (_) => const ConversationsScreen(),
        '/events': (_) => const EventsScreen(),
        '/explore': (_) => const ExploreSearchScreen(),
        '/coaches': (_) => const CoachesListScreen(),
        '/recruiters': (_) => const RecruitersListScreen(),
        '/opportunities': (_) => const OpportunitiesScreen(),
        '/applications': (_) => const ApplicationsScreen(),
        '/recognition': (_) => const RecognitionScreen(),
        '/saved': (_) => const SavedScreen(),
        '/coach-dashboard': (_) => const CoachDashboardScreen(),
        '/settings/account': (_) => const AccountScreen(),
      },
      home: const SplashScreen(),
    );
  }
}
