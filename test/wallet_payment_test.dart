import 'dart:typed_data';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cafe_date_mobile/features/services/service_support.dart';

// پاسخ‌های ساختگی شبکه: تست هرگز به کیف پول واقعی متصل نمی‌شود.
class PaymentAdapter implements HttpClientAdapter {
  int quotes = 0;
  final List<RequestOptions> payments = [];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.endsWith('/orders')) {
      quotes++;
      return ResponseBody.fromString(
        jsonEncode({
          'publicId': 'test-order',
          'title': 'بسته تست',
          'amountRials': 200000,
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    payments.add(options);
    return ResponseBody.fromString(
      jsonEncode(
        payments.length == 1
            ? {'title': 'قطع موقت ارتباط'}
            : {'status': 'Paid'},
      ),
      payments.length == 1 ? 503 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('ریال بدون از دست دادن جزء مبلغ به تومان نمایش داده می‌شود', () {
    expect(formatRialsAsTomans(5000000), '۵۰۰,۰۰۰ تومان');
    expect(formatRialsAsTomans(11), '۱٫۱ تومان');
    expect(formatRialsAsTomans(-11), '-۱٫۱ تومان');
    expect(normalizeNumberInput('۱۲٣'), '123');
  });
  test('شناسه درخواست معتبر و یکتا است', () {
    final ids = List.generate(100, (_) => createRequestId());
    expect(ids.toSet().length, 100);
    expect(
      ids.every(
        (id) => RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ).hasMatch(id),
      ),
      isTrue,
    );
  });
  testWidgets('تلاش مجدد پرداخت همان سفارش را می‌فرستد و خرید تازه نمی‌سازد', (
    tester,
  ) async {
    final adapter = PaymentAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () => payFromWallet(
                context,
                dio,
                kind: 'ProfileBoost',
                productId: 'package',
              ),
              child: const Text('خرید'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('خرید'));
    await tester.pumpAndSettle();
    expect(find.textContaining('۲۰,۰۰۰ تومان'), findsOneWidget);
    await tester.tap(find.text('پرداخت از کیف پول'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بررسی و تلاش دوباره'));
    await tester.pumpAndSettle();
    expect(adapter.quotes, 1);
    expect(adapter.payments.length, 2);
    expect(adapter.payments[0].path, adapter.payments[1].path);
    expect(
      adapter.payments[0].data['requestId'],
      adapter.payments[1].data['requestId'],
    );
  });
  testWidgets('انصراف از تأیید خرید هیچ پرداختی انجام نمی‌دهد', (tester) async {
    final adapter = PaymentAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () => payFromWallet(
                context,
                dio,
                kind: 'ProfileBoost',
                productId: 'package',
              ),
              child: const Text('خرید'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('خرید'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    expect(adapter.payments, isEmpty);
  });
}
