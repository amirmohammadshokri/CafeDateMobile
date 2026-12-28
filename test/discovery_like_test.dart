import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cafe_date_mobile/features/profile/presentation/widgets/discovery_like_button.dart';

void main() {
  testWidgets(
    'Like retries reuse the request ID and success disables repeated taps',
    (tester) async {
      final requests = <String>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sendDiscoveryLikeProvider.overrideWithValue((
              target,
              request,
            ) async {
              expect(target, 'target');
              requests.add(request);
              if (requests.length == 1) throw Exception('network');
              return false;
            }),
          ],
          child: const MaterialApp(
            home: Scaffold(body: DiscoveryLikeButton(profileId: 'target')),
          ),
        ),
      );
      await tester.tap(find.byTooltip('لایک'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('لایک'));
      await tester.pumpAndSettle();
      expect(requests.length, 2);
      expect(requests[0], requests[1]);
      expect(find.byTooltip('لایک شده'), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNull,
      );
    },
  );
  testWidgets('Persisted like is shown without a new request', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: DiscoveryLikeButton(
              profileId: 'target',
              initiallyLiked: true,
            ),
          ),
        ),
      ),
    );
    expect(find.byTooltip('لایک شده'), findsOneWidget);
    expect(
      tester.widget<IconButton>(find.byType(IconButton)).onPressed,
      isNull,
    );
  });
}
