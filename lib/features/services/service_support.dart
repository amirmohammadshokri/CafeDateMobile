import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers/network_providers.dart';
import '../auth/presentation/controllers/auth_controller.dart';
import '../../core/network/error_mapping/map_exception.dart';
import '../../shared/presentation/widgets/persian_date_field.dart';

String createRequestId() {
  final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final h = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

String formatPersianNumber(Object? value) =>
    '${value ?? ''}'.split('').map((c) {
      final i = int.tryParse(c);
      return i == null ? c : '۰۱۲۳۴۵۶۷۸۹'[i];
    }).join();
// مقدار ذخیره‌شده ریال است؛ فقط برای نمایش به تومان تبدیل می‌شود.
String formatRialsAsTomans(Object? rials) {
  final amount = (rials as num? ?? 0).toInt();
  final wholeTomans = (amount.abs() ~/ 10).toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]},',
  );
  final fraction = amount.abs() % 10;
  final text =
      '${amount < 0 ? '-' : ''}$wholeTomans${fraction == 0 ? '' : '٫$fraction'}';
  return '${formatPersianNumber(text)} تومان';
}

String normalizeNumberInput(String value) {
  for (var index = 0; index < 10; index++) {
    value = value
        .replaceAll('۰۱۲۳۴۵۶۷۸۹'[index], '$index')
        .replaceAll('٠١٢٣٤٥٦٧٨٩'[index], '$index');
  }
  return value;
}

String formatServiceDate(Object? value) {
  final d = DateTime.tryParse('$value');
  if (d == null) return '—';
  final t = d.toUtc().add(const Duration(hours: 3, minutes: 30));
  return '${formatPersianDate(t)} · ${formatPersianNumber(t.hour.toString().padLeft(2, '0'))}:${formatPersianNumber(t.minute.toString().padLeft(2, '0'))}';
}

String translateServiceStatus(Object? value) =>
    const <String, String>{
      'Requested': 'در انتظار پاسخ',
      'Confirmed': 'تأییدشده',
      'Declined': 'ردشده',
      'Cancelled': 'لغوشده',
      'Completed': 'انجام‌شده',
      'Pending': 'در حال بررسی',
      'Approved': 'تأییدشده',
      'Rejected': 'نیازمند اصلاح مدارک',
      'Paid': 'پرداخت‌شده',
      'Quoted': 'پرداخت‌نشده',
      'Refunded': 'بازپرداخت‌شده',
      'GiftCredit': 'اعتبار هدیه',
      'SandboxCredit': 'شارژ آزمایشی زرین‌پال',
      'Created': 'درخواست اولیه',
      'Redirected': 'در انتظار پرداخت',
      'PendingVerification': 'در انتظار تأیید درگاه',
      'Failed': 'تأییدنشده',
      'CashCredit': 'شارژ نقدی',
      'Purchase': 'خرید',
      'Refund': 'بازگشت اعتبار',
      'NationalId': 'کارت ملی',
      'License': 'جواز کسب',
      'Contract': 'قرارداد',
      'Free': 'رایگان',
    }['$value'] ??
    '$value';
void showServiceMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

final servicePreferencesProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
      ref.watch(
        authControllerProvider.select((s) => s.asData?.value.user?.publicId),
      );
      return (await ref
              .watch(dioProvider)
              .get<Map<String, dynamic>>('/me/services/preferences'))
          .data!;
    });
final venueServiceProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  ref.watch(
    authControllerProvider.select((s) => s.asData?.value.user?.publicId),
  );
  return (await ref
          .watch(dioProvider)
          .get<Map<String, dynamic>>('/me/services/venue'))
      .data!;
});

class ServiceFailure extends StatelessWidget {
  const ServiceFailure({super.key, required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(mapException(error).message),
        TextButton(onPressed: retry, child: const Text('تلاش دوباره')),
      ],
    ),
  );
}

/// A quote is created once; every retry pays that same order, preventing duplicate purchases.
Future<bool> payFromWallet(
  BuildContext context,
  Dio dio, {
  required String kind,
  required String productId,
  bool venue = false,
  int? period,
}) async {
  try {
    final order = (await dio.post<Map<String, dynamic>>(
      '/me/services/orders',
      queryParameters: {'venue': venue},
      data: {
        'requestId': createRequestId(),
        'kind': kind,
        'productPublicId': productId,
        'period': period,
      },
    )).data!;
    if (!context.mounted) return false;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(order['title'] as String? ?? 'تأیید خرید'),
        content: Text(
          'مبلغ نهایی: ${formatRialsAsTomans(order['amountRials'])}\nابتدا اعتبار هدیه و سپس اعتبار نقدی مصرف می‌شود.\nپس از تأیید، هزینه از کیف پول کسر و خدمت فعال می‌شود.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('پرداخت از کیف پول'),
          ),
        ],
      ),
    );
    if (yes != true) return false;
    final id = createRequestId();
    while (true) {
      try {
        await dio.post(
          '/me/services/orders/${order['publicId']}/pay',
          data: {'requestId': id},
        );
        if (context.mounted)
          showServiceMessage(context, 'خرید با موفقیت ثبت شد.');
        return true;
      } catch (e) {
        if (!context.mounted) return false;
        final retry = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('پرداخت تأیید نشد'),
            content: Text(
              '${mapException(e).message}\nدر صورت قطع ارتباط، تکرار همین پرداخت هزینهٔ تکراری ندارد. نتیجه را در تاریخچهٔ کیف پول هم می‌توانید ببینید.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('بستن'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('بررسی و تلاش دوباره'),
              ),
            ],
          ),
        );
        if (retry != true) return false;
      }
    }
  } catch (e) {
    if (context.mounted) showServiceMessage(context, mapException(e).message);
    return false;
  }
}
