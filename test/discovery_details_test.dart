import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cafe_date_mobile/app/theme/app_theme.dart';
import 'package:cafe_date_mobile/features/profile/presentation/widgets/discovery_list.dart';

void main() {
  testWidgets('مشخصات کامل فقط پس از بازکردن جزئیات نمایش داده می‌شود', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final item = <String, dynamic>{
      'interestSimilarityPercent': 80,
      'profile': {
        'publicId': 'test',
        'displayName': 'کاربر آزمایشی',
        'age': 25,
        'bio': 'معرفی کوتاه',
        'photoPublicIds': <String>[],
        'relationshipGoal': 1,
        'job': 'شغل مخصوص جزئیات',
        'selections': <Map<String, dynamic>>[],
      },
    };
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: createTheme(),
          home: Scaffold(
            body: SingleChildScrollView(child: DiscoveryProfileCard(item)),
          ),
        ),
      ),
    );
    expect(find.text('شغل مخصوص جزئیات'), findsNothing);
    await tester.ensureVisible(find.text('مشاهدهٔ جزئیات'));
    await tester.tap(find.text('مشاهدهٔ جزئیات'));
    await tester.pumpAndSettle();
    expect(find.text('شغل مخصوص جزئیات'), findsOneWidget);
    expect(find.byTooltip('بستن جزئیات'), findsOneWidget);
    await tester.tap(find.byTooltip('بستن جزئیات'));
    await tester.pumpAndSettle();
    expect(find.text('شغل مخصوص جزئیات'), findsNothing);
  });
}
