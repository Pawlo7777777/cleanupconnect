// main.dart (updated with proper null handling)
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'config/firebase_config.dart';
import 'providers/auth_provider.dart';
import 'providers/event_provider.dart';
import 'providers/user_provider.dart';
import 'providers/notification_provider.dart';
import 'utils/app_routes.dart';
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Already initialized — safe to ignore on hot restart
    print('Firebase initialization: $e');
  }
  runApp(const CleanUpConnectApp());
}

class CleanUpConnectApp extends StatelessWidget {
  const CleanUpConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),

        ChangeNotifierProvider(create: (_) => UserProvider()),

        ChangeNotifierProxyProvider<AuthProvider, EventProvider>(
          create: (_) => EventProvider(),
          update: (_, auth, eventProvider) {
            if (eventProvider == null) return EventProvider();
            eventProvider.setAuthProvider(auth);
            return eventProvider;
          },
        ),

        // NotificationProvider - auto-listen when user is authenticated
        ChangeNotifierProxyProvider<AuthProvider, NotificationProvider>(
          create: (_) => NotificationProvider(),
          update: (_, auth, notificationProvider) {
            // Ensure we always return a non-null NotificationProvider
            final provider = notificationProvider ?? NotificationProvider();

            // Auto-start listening when user is logged in
            if (auth.isAuthenticated && auth.user != null) {
              // Use addPostFrameCallback to avoid calling during build
              WidgetsBinding.instance.addPostFrameCallback((_) {
                provider.listenToNotifications(auth.user!.uid);
              });
            } else if (!auth.isAuthenticated) {
              // Clear notifications when user logs out
              provider.clearNotifications();
            }

            return provider;
          },
        ),
      ],
      child: MaterialApp.router(
        title: 'CleanUpConnect',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: AppRoutes.router,
      ),
    );
  }
}