class AppConstants {
  // App info
  static const String appName = 'CleanUpConnect';
  static const String appTagline = 'Connect. Clean. Change.';

  // Cloudinary — replace these with your actual values from cloudinary.com
  static const String cloudinaryCloudName = 'dojfutnt5';
  static const String cloudinaryUploadPreset = 'cleanupconnect';

  // Firebase Realtime Database nodes
  static const String usersNode = 'users';
  static const String eventsNode = 'events';

  // Event statuses
  static const String statusUpcoming = 'upcoming';
  static const String statusOngoing = 'ongoing';
  static const String statusCompleted = 'completed';
  static const String statusCancelled = 'cancelled';

  // User roles
  static const String roleOrganizer = 'organizer';
  static const String roleVolunteer = 'volunteer';

  // UI
  static const double defaultPadding = 16.0;
  static const double cardRadius = 12.0;
}