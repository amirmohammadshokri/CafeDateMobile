import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cafe_date_mobile/features/profile/domain/like_notification_state.dart';
import 'package:cafe_date_mobile/features/profile/providers/discovery_activity_providers.dart';
import 'package:cafe_date_mobile/features/profile/presentation/widgets/like_notification_listener.dart';
import 'package:cafe_date_mobile/features/profile/presentation/pages/my_profile_view_page.dart';
import 'package:cafe_date_mobile/features/services/reservation_counter.dart';

void main() {
  test('Reading older likes never creates another new-like alert', () {
    const old = '2026-12-25T10:00:00Z';
    const next = '2026-12-25T11:00:00Z';
    expect(
      hasNewUnreadLikes(unread: 1, previousUnread: null, latest: old),
      true,
    );
    expect(
      hasNewUnreadLikes(
        unread: 1,
        previousUnread: 1,
        latest: old,
        previousLatest: old,
      ),
      false,
    );
    expect(
      hasNewUnreadLikes(
        unread: 1,
        previousUnread: 2,
        latest: old,
        previousLatest: next,
      ),
      false,
    );
    expect(
      hasNewUnreadLikes(
        unread: 1,
        previousUnread: 1,
        latest: next,
        previousLatest: old,
      ),
      true,
    );
    expect(hasNewUnreadLikes(unread: 0, previousUnread: 1), false);
  });
  testWidgets('Unread likes have a Persian badge', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          receivedLikeCountProvider.overrideWith(
            (ref) async => {'unreadCount': 2, 'totalCount': 4},
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: LikeReceivedBadge(child: Icon(Icons.favorite))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('۴'), findsOneWidget);
  });
  testWidgets('Venue and personal reservation badges use their correct count', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reservationCountsProvider(
            true,
          ).overrideWith((ref) async => {'pendingCount': 3, 'activeCount': 5}),
          reservationCountsProvider(
            false,
          ).overrideWith((ref) async => {'pendingCount': 3, 'activeCount': 5}),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ReservationCountBadge(venue: true, child: Icon(Icons.store)),
                ReservationCountBadge(child: Icon(Icons.event)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('۳'), findsOneWidget);
    expect(find.text('۵'), findsOneWidget);
  });
  testWidgets('Own birthday has both calendars and an edit action below it', (
    tester,
  ) async {
    var editing = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileBirthdayActions(
            birth: DateTime(2000, 1, 1),
            onEdit: () => editing = true,
          ),
        ),
      ),
    );
    expect(find.textContaining('تاریخ تولد:'), findsOneWidget);
    expect(find.textContaining('۲۰۰۰/۰۱/۰۱'), findsOneWidget);
    await tester.tap(find.text('ویرایش پروفایل'));
    expect(editing, true);
  });
}
