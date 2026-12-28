import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers/network_providers.dart';
import 'service_support.dart';

class WalletPage extends ConsumerStatefulWidget {
  const WalletPage({super.key, required this.venue});
  final bool venue;
  @override
  ConsumerState<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends ConsumerState<WalletPage> {
  Map<String, dynamic>? wallet;
  List<Map<String, dynamic>> history = [], orders = [];
  Object? error;
  bool loading = true;
  int skip = 0, total = 0;
  bool purchases = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      final q = {'venue': widget.venue};
      final w = await dio.get<Map<String, dynamic>>(
        '/me/services/wallet',
        queryParameters: q,
      );
      final rows = await dio.get<Map<String, dynamic>>(
        purchases ? '/me/services/orders' : '/me/services/wallet/history',
        queryParameters: {...q, 'skip': skip, 'take': 20},
      );
      if (!mounted) return;
      setState(() {
        wallet = w.data;
        total = rows.data!['totalCount'] as int;
        final items = (rows.data!['items'] as List)
            .cast<Map<String, dynamic>>();
        if (purchases) {
          orders = items;
        } else {
          history = items;
        }
      });
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.venue ? 'کیف پول مکان' : 'کیف پول من'),
      actions: [
        IconButton(
          onPressed: loading ? null : load,
          icon: const Icon(Icons.refresh),
          tooltip: 'تازه‌سازی',
        ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (wallet != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, size: 40),
                    const SizedBox(height: 16),
                    Text(
                      formatRialsAsTomans(wallet!['totalRials']),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      'اعتبار نقدی: ${formatRialsAsTomans(wallet!['cashRials'])}',
                    ),
                    Text(
                      'اعتبار هدیه: ${formatRialsAsTomans(wallet!['giftRials'])}',
                    ),
                    if (wallet!['isBlocked'] == true)
                      const Text('کیف پول مسدود است؛ با پشتیبانی تماس بگیرید.'),
                  ],
                ),
              ),
            ),
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'اعتبار هدیه قابل برداشت نیست. شارژ از زرین‌پال قابل پیگیری است؛ برداشت وجه به‌زودی.',
            ),
          ),
          FilledButton.icon(
            onPressed: () => context.push('/topup').then((_) => load()),
            icon: const Icon(Icons.add_card),
            label: const Text('شارژ و پیگیری زرین‌پال'),
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('گردش حساب')),
              ButtonSegment(value: true, label: Text('خریدها')),
            ],
            selected: {purchases},
            onSelectionChanged: loading
                ? null
                : (s) {
                    setState(() {
                      purchases = s.first;
                      skip = 0;
                    });
                    load();
                  },
          ),
          const SizedBox(height: 16),
          if (loading) const LinearProgressIndicator(),
          if (error != null) ServiceFailure(error: error!, retry: load),
          if (!loading && error == null) ...[
            if ((purchases ? orders : history).isEmpty)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Text('موردی ثبت نشده است.'),
              ),
            for (final row in purchases ? orders : history)
              Card(
                child: ListTile(
                  title: Text(
                    purchases
                        ? '${row['title']}'
                        : translateServiceStatus(row['kind']),
                  ),
                  subtitle: Text(
                    purchases
                        ? '${translateServiceStatus(row['status'])}\n${formatServiceDate(row['createdAt'])}'
                        : '${row['reason']}\n${formatServiceDate(row['createdAt'])}\nمانده: ${formatRialsAsTomans(row['balanceAfterRials'])}',
                  ),
                  trailing: Text(formatRialsAsTomans(row['amountRials'])),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: skip == 0
                      ? null
                      : () {
                          skip -= 20;
                          load();
                        },
                  child: const Text('قبلی'),
                ),
                Text(
                  '${formatPersianNumber(skip + 1)} / ${formatPersianNumber(total)}',
                ),
                TextButton(
                  onPressed: skip + 20 >= total
                      ? null
                      : () {
                          skip += 20;
                          load();
                        },
                  child: const Text('بعدی'),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}
