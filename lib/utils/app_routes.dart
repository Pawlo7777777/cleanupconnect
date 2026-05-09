import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../models/event_model.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/organizer/organizer_dashboard.dart';
import '../screens/organizer/create_event_screen.dart';
import '../screens/organizer/edit_event_screen.dart';
import '../screens/volunteer/volunteer_dashboard.dart';
import '../screens/volunteer/browse_events_screen.dart';
import '../screens/volunteer/notification_screen.dart';
import '../screens/volunteer/profile_screen.dart';
import '../screens/volunteer/event_details_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';

  // Organizer routes
  static const String organizerDashboard = '/organizer';
  static const String createEvent = '/organizer/create-event';
  static const String editEvent = '/organizer/edit-event';

  // Volunteer routes
  static const String volunteerDashboard = '/volunteer';
  static const String browseEvents = '/volunteer/browse';
  static const String eventDetails = '/volunteer/event-details';
  static const String notifications = '/volunteer/notifications';
  static const String profile = '/volunteer/profile';

  static final router = GoRouter(
    initialLocation: splash,
    redirect: (context, state) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final isAuth = authProvider.isAuthenticated;
      final isOnAuth = state.matchedLocation == login ||
          state.matchedLocation == register ||
          state.matchedLocation == splash;

      if (!isAuth && !isOnAuth) return login;

      // Redirect based on role after authentication
      if (isAuth && isOnAuth) {
        final user = authProvider.user;
        if (user?.role == 'organizer') {
          return organizerDashboard;
        } else if (user?.role == 'volunteer') {
          return volunteerDashboard;
        }
      }

      return null;
    },
    routes: [
      // Auth routes
      GoRoute(
        path: splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Organizer routes
      GoRoute(
        path: organizerDashboard,
        name: 'organizerDashboard',
        builder: (context, state) => const OrganizerDashboard(),
      ),
      GoRoute(
        path: createEvent,
        name: 'createEvent',
        builder: (context, state) => const CreateEventScreen(),
      ),
      GoRoute(
        path: editEvent,
        name: 'editEvent',
        builder: (context, state) {
          // Safely cast and handle null
          final event = state.extra as EventModel?;
          if (event == null) {
            // Show error and redirect back
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Event data not found'),
                  backgroundColor: Colors.red,
                ),
              );
              Navigator.pop(context);
            });
            return const SizedBox.shrink();
          }
          return EditEventScreen(event: event);
        },
      ),

      // Volunteer routes
      GoRoute(
        path: volunteerDashboard,
        name: 'volunteerDashboard',
        builder: (context, state) => const VolunteerDashboard(),
      ),
      GoRoute(
        path: browseEvents,
        name: 'browseEvents',
        builder: (context, state) => const BrowseEventsScreen(),
      ),
      GoRoute(
        path: eventDetails,
        name: 'eventDetails',
        builder: (context, state) {
          final eventId = state.extra as String?;
          if (eventId == null || eventId.isEmpty) {
            return const Scaffold(
              body: Center(child: Text('Event ID not found')),
            );
          }
          return EventDetailsScreen(eventId: eventId);
        },
      ),
      GoRoute(
        path: notifications,
        name: 'notifications',
        builder: (context, state) => const NotificationScreen(),
      ),
      GoRoute(
        path: profile,
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Page not found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text('${state.uri}'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                final authProvider = Provider.of<AuthProvider>(context, listen: false);
                if (authProvider.isAuthenticated) {
                  if (authProvider.user?.role == 'organizer') {
                    context.go(organizerDashboard);
                  } else {
                    context.go(volunteerDashboard);
                  }
                } else {
                  context.go(login);
                }
              },
              child: const Text('Go to Dashboard'),
            ),
          ],
        ),
      ),
    ),
  );
}