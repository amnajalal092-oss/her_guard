
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '../services/firestore_service.dart';
import 'main_navigation.dart';

import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/onboarding/presentation/onboarding_page.dart';
import '../../features/onboarding/presentation/permissions_page.dart';

import '../../features/safe_journey/presentation/arrived_safely_page.dart';

import '../../features/authentication/presentation/login_page.dart';
import '../../features/authentication/presentation/register_page.dart';
import '../../features/officer_dashboard/presentation/officer_dashboard_page.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/splash',

    redirect: (context, state) async {
      final user = FirebaseAuth.instance.currentUser;
      final location = state.matchedLocation;

      final isLoggedIn = user != null;

      final isSplash = location == '/splash';

      final isAuthPage =
          location == '/login' || location == '/register';

      final isOnboardingPage =
          location == '/onboarding' || location == '/permissions';

      // USER IS NOT LOGGED IN
      if (!isLoggedIn) {
        if (isSplash || isAuthPage || isOnboardingPage) {
          return null;
        }

        // Protected pages require authentication.
        return '/login';
      }

      // CHECK APPROVED OFFICER ROLE
      bool isOfficer = false;

      try {
        isOfficer = await FirestoreService().isApprovedOfficer();
      } catch (e) {
        isOfficer = false;
      }

      final dashboard = isOfficer
          ? '/officer-dashboard'
          : '/home';

      // Allow splash to display on every app launch.
      // SplashScreen will decide where to navigate next.
      if (isSplash) {
        return null;
      }

      // Logged-in users should not revisit login/register/onboarding.
      if (isAuthPage || isOnboardingPage) {
        return dashboard;
      }

      // PROTECT OFFICER DASHBOARD
      if (location == '/officer-dashboard' && !isOfficer) {
        return '/home';
      }

      // KEEP OFFICERS IN THEIR DASHBOARD
      if (location == '/home' && isOfficer) {
        return '/officer-dashboard';
      }

      // Arrived Safely is accessible only to logged-in users.
      // Journey completion navigation is handled by journey.dart.
      return null;
    },

    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),

      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),

      GoRoute(
        path: '/permissions',
        builder: (context, state) => const PermissionsPage(),
      ),

      GoRoute(
        path: '/arrived-safely',
        builder: (context, state) => const ArrivedSafelyPage(),
      ),

      GoRoute(
        path: '/home',
        builder: (context, state) => const MainNavigation(),
      ),

      GoRoute(
        path: '/officer-dashboard',
        builder: (context, state) =>
        const OfficerDashboardPage(),
      ),

      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),

      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
    ],
  );
}
