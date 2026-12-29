import '../../shared/presentation/widgets/subscription_badge.dart';
import '../../core/network/error_mapping/map_exception.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers/network_providers.dart';
import 'service_support.dart';

class ShopPage extends ConsumerStatefulWidget {
  const ShopPage({super.key, required this.boost});
  final bool boost;
  @override
  ConsumerState<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends ConsumerState<ShopPage> {
  List<Map<String, dynamic>> items = [];
  Object? error;
  Map<String, dynamic>? boostBalance;
  String? activationRequest;
  bool loading = true, busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final r = await ref
          .read(dioProvider)
          .get(widget.boost ? '/boost-packages' : '/subscription-plans');
      final balance = widget.boost
          ? (await ref.read(dioProvider).get<Map<String, dynamic>>('/me/boost'))
                .data
          : null;
      if (mounted)
        setState(() {
          boostBalance = balance;
          items = ((widget.boost ? r.data['items'] : r.data) as List)
              .cast<Map<String, dynamic>>();
          error = null;
        });
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> buy(Map<String, dynamic> p, int? period) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final paid = await payFromWallet(
        context,
        ref.read(dioProvider),
        kind: widget.boost ? 'ProfileBoost' : 'Subscription',
        productId: p['publicId'] as String,
        period: period,
      );
      if (paid) {
        ref.invalidate(membershipProvider);
        await load();
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> activateBoost() async {
    if (busy) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('فعال‌سازی یک نوبت بوست'),
        content: const Text(
          'یک نوبت از موجودی بوست مصرف و نمایش پروفایل برای مدت بسته تقویت می‌شود.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('فعال‌سازی'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    setState(() => busy = true);
    // در قطع ارتباط، همان شناسه دوباره ارسال می‌شود تا نوبت دیگری مصرف نشود.
    activationRequest ??= createRequestId();
    try {
      await ref
          .read(dioProvider)
          .post('/me/boost/activate', data: {'requestId': activationRequest});
      activationRequest = null;
      await load();
      if (mounted) showServiceMessage(context, 'بوست پروفایل فعال شد.');
    } catch (error) {
      if (mounted) showServiceMessage(context, mapException(error).message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.boost ? 'بسته‌های بوست پروفایل' : 'خرید اشتراک'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'قیمت و دسترسی‌ها از سامانه دریافت می‌شوند. مبلغ نهایی پیش از پرداخت نمایش داده می‌شود.',
        ),
        if (boostBalance != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'موجودی بوست: ${formatPersianNumber((boostBalance!['giftCount'] as num) + (boostBalance!['purchasedCount'] as num))} نوبت',
                  ),
                  if (boostBalance!['current'] != null)
                    Text(
                      'پایان بوست: ${formatServiceDate(boostBalance!['current']['expiresAt'])}',
                    ),
                  FilledButton(
                    onPressed: busy ? null : activateBoost,
                    child: const Text('فعال‌سازی یک نوبت'),
                  ),
                ],
              ),
            ),
          ),
        if (loading || busy) const LinearProgressIndicator(),
        if (error != null) ServiceFailure(error: error!, retry: load),
        for (final p in items)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    p['title'] as String,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (p['description'] != null)
                    Text(p['description'] as String),
                  const SizedBox(height: 12),
                  if (widget.boost) ...[
                    Text('${formatPersianNumber(p['boostCount'])} نوبت بوست'),
                    Text(formatRialsAsTomans((p['priceInTomans'] as num) * 10)),
                    FilledButton(
                      onPressed: busy ? null : () => buy(p, null),
                      child: const Text('خرید با کیف پول'),
                    ),
                  ] else ...[
                    for (final f
                        in (p['features'] as List? ?? [])
                            .cast<Map<String, dynamic>>())
                      Text(
                        '${f['title'] ?? f['code'] ?? 'قابلیت'}: ${f['code'] == 'BOOST'
                            ? 'با موجودی نوبت بوست'
                            : f['code'] == 'DIRECT_CHAT'
                            ? 'با اعتبار درخواست گفتگو'
                            : f['isUnlimited'] == true
                            ? 'نامحدود'
                            : 'روزانه ${formatPersianNumber(f['dailyLimit'] ?? '—')}'}',
                      ),
                    if ((p['prices'] as List? ?? []).isEmpty)
                      const Text('پلن رایگان پس از تکمیل پروفایل فعال می‌شود.'),
                    for (final price
                        in (p['prices'] as List? ?? [])
                            .cast<Map<String, dynamic>>())
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => buy(p, price['period'] as int),
                          child: Text(
                            [
                              '${const {1: 'هفتگی', 2: 'ماهانه', 3: 'سالانه'}[price['period']]} — ${formatRialsAsTomans((price['price'] as num) * 10)}',
                              if ((price['giftChatCount'] as num? ?? 0) > 0)
                                '${formatPersianNumber(price['giftChatCount'])} اعتبار هدیهٔ گفتگو',
                            ].join('\n'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        if (!loading && error == null && items.isEmpty)
          const Text('بسته‌ای برای عرضه موجود نیست.'),
      ],
    ),
  );
}
