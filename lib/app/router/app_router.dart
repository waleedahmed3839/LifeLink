import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/admin_screen.dart';
import '../../features/ai_assistant/presentation/ai_assistant_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/auth_loading_screen.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/auth/presentation/sign_up_screen.dart';
import '../../features/auth/presentation/verify_email_screen.dart';
import '../../features/contacts/presentation/contacts_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/incidents/presentation/incidents_screen.dart';
import '../../features/map/presentation/map_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/responder/presentation/responder_screen.dart';
import '../../features/sos/presentation/request_screen.dart';
import '../../features/sos/presentation/sos_screen.dart';
import '../shell/main_shell_screen.dart';
import '../../features/safety/medical.dart';
import '../../features/safety/personal.dart';
import '../../features/safety/device_settings.dart';
import 'app_routes.dart';

/// Notifies GoRouter to re-evaluate redirects whenever auth state changes,
/// without recreating the entire [GoRouter] instance.
class _AuthRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Application router protected by Firebase Authentication state.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRefreshNotifier();
  // The welcome illustration only pauses a cold, signed-out launch.
  // An existing session can enter the app as soon as Firebase resolves.
  final intro = Timer(
    const Duration(milliseconds: 1200),
    refreshNotifier.refresh,
  );
  ref.onDispose(intro.cancel);
  ref.listen(authStateProvider, (_, _) {
    refreshNotifier.refresh();
  });
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.sos,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authAsync = ref.read(authStateProvider);
      final location = state.matchedLocation;

      // Wait for FirebaseAuth to emit the initial session before deciding.
      if (authAsync.isLoading && !authAsync.hasValue) {
        return location == AppRoutes.authLoading ? null : AppRoutes.authLoading;
      }

      final user = authAsync.asData?.value;

      if (user != null) intro.cancel();
      if (intro.isActive && !authAsync.hasError) {
        return location == AppRoutes.authLoading ? null : AppRoutes.authLoading;
      }

      // Logged-out users (or stream errors) may only access auth screens.
      if (user == null) {
        if (location == AppRoutes.authLoading && !authAsync.hasError) {
          return AppRoutes.onboarding;
        }
        return AppRoutes.unauthenticatedRoutes.contains(location)
            ? null
            : AppRoutes.login;
      }

      // Signed-in users must verify their email before entering protected routes.
      if (!user.emailVerified) {
        return location == AppRoutes.verifyEmail ? null : AppRoutes.verifyEmail;
      }

      // Signed-in & verified users leave auth-only screens for the main app.
      if (AppRoutes.authFlowRoutes.contains(location)) {
        return AppRoutes.sos;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.authLoading,
        name: 'authLoading',
        builder: (context, state) => const AuthLoadingScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        name: 'signUp',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgotPassword',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        name: 'verifyEmail',
        builder: (context, state) => const VerifyEmailScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.sos,
                name: 'sos',
                builder: (context, state) => const SosScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.map,
                name: 'map',
                builder: (context, state) => const MapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                name: 'history',
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.auth,
                name: 'auth',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.medical,
        builder: (context, state) => const MedicalPage(),
      ),
      GoRoute(
        path: AppRoutes.qr,
        builder: (context, state) => const MedicalPage(qr: true),
      ),
      GoRoute(
        path: AppRoutes.safety,
        builder: (context, state) => const PersonalPage(),
      ),
      GoRoute(
        path: AppRoutes.privacy,
        builder: (context, state) => const PrivacyPage(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationPage(),
      ),
      GoRoute(
        path: AppRoutes.language,
        builder: (context, state) => const LanguagePage(),
      ),
      GoRoute(
        path: AppRoutes.apply,
        builder: (context, state) => const ApplicationPage(),
      ),
      GoRoute(
        path: AppRoutes.request,
        name: 'request',
        builder: (context, state) => const RequestScreen(),
      ),
      GoRoute(
        path: AppRoutes.account,
        name: 'account',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: AppRoutes.contacts,
        name: 'contacts',
        builder: (context, state) => const ContactsScreen(),
      ),
      GoRoute(
        path: AppRoutes.incidents,
        name: 'incidents',
        builder: (context, state) => const IncidentsScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiAssistant,
        name: 'aiAssistant',
        builder: (context, state) => const AiAssistantScreen(),
      ),
      GoRoute(
        path: AppRoutes.responder,
        name: 'responder',
        builder: (context, state) => const ResponderScreen(),
      ),
      GoRoute(
        path: AppRoutes.admin,
        name: 'admin',
        builder: (context, state) => const AdminScreen(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
