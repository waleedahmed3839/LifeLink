/// Shared app-wide constants used across LifeLink.
class AppConstants {
  AppConstants._();

  static const String appName = 'LifeLink';
  static const String appTagline = 'Real-Time Emergency & Community Assistance';
  static const String androidPackageId = 'com.waleedahmed.lifelink';

  // Firestore collection names.
  static const String usersCollection = 'users';
  static const String contactsSubcollection = 'contacts';
  static const String sosAlertsCollection = 'sos_alerts';
  static const String incidentsCollection = 'community_reports';
  static const String responderApplicationsCollection = 'responder_applications';
}
