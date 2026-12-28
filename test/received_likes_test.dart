import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cafe_date_mobile/features/profile/providers/discovery_activity_providers.dart';
import 'package:cafe_date_mobile/features/profile/presentation/widgets/received_likes_panel.dart';

void main() {
  testWidgets(
    'Locked plan never shows liker identity even if a profile is present',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            receivedLikeCountProvider.overrideWith(
              (ref) async => {
                'unreadCount': 0,
                'totalCount': 1,
                'sentCount': 0,
              },
            ),
            receivedLikesProvider(0).overrideWith(
              (ref) async => {
                'canViewFullProfile': false,
                'totalCount': 1,
                'items': [
                  {
                    'firstName': 'Secret',
                    'profile': {'firstName': 'Secret'},
                    'blurredPhotoUrl': null,
                  },
                ],
              },
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: ReceivedLikesPanel()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Secret'), findsNothing);
      expect(find.text('یک نفر تو را پسندیده'), findsOneWidget);
      expect(find.text('مشاهده پلن‌های پلاس و پرو'), findsOneWidget);
    },
  );
}
