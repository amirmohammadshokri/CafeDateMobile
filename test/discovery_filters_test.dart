import 'package:cafe_date_mobile/features/locations/domain/nearby_filter.dart';
import 'package:cafe_date_mobile/shared/presentation/widgets/subscription_filter_badges.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cafe_date_mobile/features/profile/domain/discovery_filters.dart';
import 'package:flutter/material.dart';
import 'package:cafe_date_mobile/shared/presentation/widgets/subscription_badge.dart';

void main() {
  test('Radius and name are sent with API parameter names', () {
    const filters = DiscoveryFilters(search: '@Nearby', nearby: NearbyFilter(latitude: 35, longitude: 51, radiusKm: 5));
    expect(filters.toQuery(0)['radiusKm'], 5);
    expect(filters.toQuery(0)['centerLatitude'], 35);
    expect(filters.toQuery(0)['search'], '@Nearby');
  });
  testWidgets('Subscription is selected with a badge', (tester) async {
    int? selected;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SubscriptionFilterBadges(value: null, onChanged: (value) => selected = value))));
    await tester.tap(find.text('پرو'));
    expect(selected, 3);
    await tester.tap(find.text('همه'));
    expect(selected, isNull);
  });

  test('Default gender is opposite and all genders stays explicit', () {
    expect(DiscoveryFilters.forProfileGender(0).gender, 1);
    expect(DiscoveryFilters.forProfileGender(1).gender, 0);
    expect(DiscoveryFilters.forProfileGender(2).gender, isNull);
    expect(const DiscoveryFilters().toQuery(0)['useDefaultGender'], false);
    expect(const DiscoveryFilters().toQuery(0).containsKey('gender'), false);
  });
  test('فیلترها با نام پارامترهای بک‌اند ارسال می‌شوند', () {
    const filters = DiscoveryFilters(
      minAge: 25,
      maxAge: 35,
      gender: 1,
      cityId: 'city',
      provinceId: 'province',
      goal: 3,
      planCode: 3,
      interestId: 'interest',
      languageId: 'language',
      onlyWithPhoto: true,
    );
    expect(filters.toQuery(20), containsPair('subscriptionPlanCode', 3));
    expect(filters.toQuery(20), containsPair('cityPublicId', 'city'));
    expect(filters.toQuery(20), containsPair('minAge', 25));
    expect(filters.toQuery(20), containsPair('gender', 1));
    expect(filters.count, 9);
  });
  test('پاک‌کردن فیلترها محدودیت‌های قبلی را ارسال نمی‌کند', () {
    expect(
      const DiscoveryFilters().toQuery(0).containsKey('cityPublicId'),
      isFalse,
    );
    expect(const DiscoveryFilters().count, 0);
  });
  testWidgets(
    'نشان رایگان نمایش ندارد و نشان پرو با تأیید هویت اشتباه نمی‌شود',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SubscriptionBadge(planCode: 1))),
      );
      expect(find.text('پرو'), findsNothing);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SubscriptionBadge(planCode: 3))),
      );
      expect(find.text('پرو'), findsOneWidget);
      expect(find.byIcon(Icons.verified), findsNothing);
    },
  );
}
