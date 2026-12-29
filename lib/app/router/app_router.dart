import '../../features/profile/presentation/pages/my_profile_view_page.dart';
import '../../features/chat/presentation/pages/chat_inbox_page.dart';
import '../../features/chat/presentation/pages/chat_settings_page.dart';
import '../../features/chat/presentation/pages/chat_thread_page.dart';
import '../../features/services/top_up_page.dart';
import '../../features/services/wallet_page.dart';
import '../../features/services/service_preferences_page.dart';
import '../../features/services/venue_services_page.dart';
import '../../features/services/shop_page.dart';
import '../../features/services/reservations_page.dart';
import '../../features/venues/presentation/pages/business_owner_page.dart';
import '../../features/profile/presentation/pages/completion_gate_page.dart';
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
        if (path == '/profile' && value.user!.isVenueOwner) {
          return '/owner-profile';
        }
        return path == '/setup-check' ||
                path == '/home' ||
                path == '/locations' ||
                path == '/profile' ||
                (path == '/my-profile' && !value.user!.isVenueOwner) ||
                path == '/wallet' ||
                path == '/topup' ||
                path == '/reservations' ||
                (!value.user!.isVenueOwner &&
                    (path == '/services' ||
                        path == '/shop' ||
                        path == '/chat' ||
                        path.startsWith('/chat/'))) ||
                (value.user!.isVenueOwner && path == '/venue-services') ||
                ((path == '/place' || path == '/owner-profile') &&
                    value.user!.isVenueOwner)
            ? null
            : '/setup-check';
      }
      if (path == '/otp' && value.challenge != null) {
        return null;
      }
      return path == '/login' ? null : '/login';
    },
    routes: [
      GoRoute(path: '/chat', builder: (_, _) => const ChatInboxPage()),
      GoRoute(
        path: '/chat/settings',
        builder: (_, _) => const ChatSettingsPage(),
      ),
      GoRoute(
        path: '/chat/thread/:id',
        builder: (_, state) => ChatThreadPage(
          key: ValueKey(state.pathParameters['id']),
          conversationId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/topup',
        builder: (_, _) => TopUpPage(
          venue:
              ref
                  .read(authControllerProvider)
                  .asData
                  ?.value
                  .user
                  ?.isVenueOwner ==
              true,
        ),
      ),
      GoRoute(
        path: '/wallet',
        builder: (_, _) => WalletPage(
          venue:
              ref
                  .read(authControllerProvider)
                  .asData
                  ?.value
                  .user
                  ?.isVenueOwner ==
              true,
        ),
      ),
      GoRoute(
        path: '/services',
        builder: (_, _) => const ServicePreferencesPage(),
      ),
      GoRoute(
        path: '/venue-services',
        builder: (_, _) => const VenueServicesPage(),
      ),
      GoRoute(
        path: '/shop',
        builder: (_, s) =>
            ShopPage(boost: s.uri.queryParameters['kind'] == 'boost'),
      ),
      GoRoute(
        path: '/reservations',
        builder: (_, _) => ReservationsPage(
          venue:
              ref
                  .read(authControllerProvider)
                  .asData
                  ?.value
                  .user
                  ?.isVenueOwner ==
              true,
        ),
      ),

      GoRoute(path: '/session', builder: (_, _) => const SessionPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/otp', builder: (_, _) => const OtpPage()),
      GoRoute(
        path: '/setup-check',
        builder: (_, _) => const CompletionGatePage(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, state) => HomePage(
          initialTab:
              (state.uri.queryParameters['section'] == 'advertising' ||
                  state.uri.queryParameters['section'] == 'venues')
              ? 3
              : 0,
        ),
      ),
      GoRoute(path: '/locations', builder: (_, _) => const LocationsPage()),
      GoRoute(
        path: '/my-profile',
        builder: (_, _) => const MyProfileViewPage(),
      ),
      GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
      GoRoute(
        path: '/owner-profile',
        builder: (_, _) => const BusinessOwnerPage(),
      ),
      GoRoute(path: '/place', builder: (_, _) => const PlacePage()),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
