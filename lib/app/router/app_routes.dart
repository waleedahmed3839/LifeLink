/// Centralized route paths and names for GoRouter.
///
/// Keeping route strings in one place prevents typos as the app grows.
class AppRoutes {
  AppRoutes._();

  // Authentication & startup routes
  static const String authLoading = '/auth-loading';
  static const String onboarding = '/welcome';
  static const String login = '/login';
  static const String signUp = '/sign-up';
  static const String forgotPassword = '/forgot-password';
  static const String verifyEmail = '/verify-email';

  // Primary protected bottom navigation tabs
  static const String sos = '/sos';
  static const String map = '/map';
  static const String history = '/history';
  static const String auth = '/auth';

  // Protected standalone flows & role-specific areas
  static const String medical = '/medical';
  static const String qr = '/qr';
  static const String safety = '/safety';
  static const String privacy = '/privacy';
  static const String notifications = '/notifications';
  static const String language = '/language';
  static const String apply = '/apply';
  static const String request = '/emergency';
  static const String account = '/account';
  static const String incidents = '/incidents';
  static const String contacts = '/contacts';
  static const String aiAssistant = '/ai-assistant';

  static const String responder = '/responder';
  static const String admin = '/admin';

  static const Set<String> unauthenticatedRoutes = {
    onboarding,
    login,
    signUp,
    forgotPassword,
  };

  static const Set<String> authFlowRoutes = {
    authLoading,
    onboarding,
    login,
    signUp,
    forgotPassword,
    verifyEmail,
  };
}
