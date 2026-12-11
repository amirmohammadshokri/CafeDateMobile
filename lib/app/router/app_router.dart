import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/otp_page.dart';
import '../../features/auth/presentation/pages/session_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/locations/presentation/locations_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/venues/presentation/pages/place_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authControllerProvider, (_, _) {
    refresh.value++;
  });
  final router = GoRouter(
    initialLocation: '/session',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final path = state.uri.path;
      if (auth.isLoading || auth.hasError) {
        return path == '/session' ? null : '/session';
      }
      final value = auth.asData!.value;
      if (value.user != null) {
        return path == '/home' || path == '/locations' || path == '/profile' || (path == '/place' && value.user!.roles.contains('BusinessOwner')) ? null : '/home';
      }
      if (path == '/otp' && value.challenge != null) {
        return null;
      }
      return path == '/login' ? null : '/login';
    },
    routes: [
      GoRoute(path: '/session', builder: (_, _) => const SessionPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/otp', builder: (_, _) => const OtpPage()),
      GoRoute(path: '/home', builder: (_, _) => const HomePage()),
      GoRoute(path: '/locations', builder: (_, _) => const LocationsPage()),
      GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
      GoRoute(path: '/place', builder: (_, _) => const PlacePage()),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
