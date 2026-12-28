import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/providers/network_providers.dart';
import '../../core/network/error_mapping/map_exception.dart';
import 'service_support.dart';

class TopUpPage extends ConsumerStatefulWidget {
  const TopUpPage({super.key, required this.venue});
  final bool venue;
  @override
  ConsumerState<TopUpPage> createState() => _TopUpPageState();
}

class _TopUpPageState extends ConsumerState<TopUpPage>
    with WidgetsBindingObserver {
  final form = GlobalKey<FormState>();
  final amount = TextEditingController(text: '10000');
  Map<String, dynamic>? config;
  List<Map<String, dynamic>> payments = [];
  Object? error;
  bool loading = true, busy = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    amount.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !busy) load();
  }

  Future<void> load() async {
    if (!mounted) return;
    setState(() => loading = true);
    try {
      final dio = ref.read(dioProvider);
      final responses = await Future.wait([
        dio.get<Map<String, dynamic>>(
          '/me/services/wallet/topups/configuration',
        ),
        dio.get<Map<String, dynamic>>(
          '/me/services/wallet/topups',
          queryParameters: {'venue': widget.venue, 'take': 100},
        ),
      ]);
      if (mounted)
        setState(() {
          config = responses[0].data;
          payments = (responses[1].data!['items'] as List)
              .cast<Map<String, dynamic>>();
          error = null;
        });
    } catch (error) {
      if (mounted) setState(() => this.error = error);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> openPayment(Map<String, dynamic> payment) async {
    final url = Uri.tryParse(payment['paymentUrl'] as String? ?? '');
    if (url == null ||
        url.scheme != 'https' ||
        !{'payment.zarinpal.com', 'sandbox.zarinpal.com'}.contains(url.host)) {
      if (mounted)
        showServiceMessage(
          context,
          'آدرس معتبر درگاه موجود نیست؛ وضعیت را بررسی کنید.',
        );
      return;
    }
    if (!await launchUrl(url, mode: LaunchMode.externalApplication) && mounted)
      showServiceMessage(
        context,
        'مرورگر باز نشد؛ از «ادامهٔ پرداخت» دوباره تلاش کنید.',
      );
  }

  Future<void> create() async {
    if (busy || !form.currentState!.validate()) return;
    final rials = int.parse(normalizeNumberInput(amount.text)) * 10;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('تأیید مبلغ شارژ'),
        content: Text(
          '${formatRialsAsTomans(rials)}\n${config!['useSandbox'] == true ? 'این پرداخت آزمایشی است و به اعتبار غیرقابل برداشت اضافه می‌شود.' : 'پس از تأیید زرین‌پال به اعتبار نقدی اضافه می‌شود.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('رفتن به زرین‌پال'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    setState(() => busy = true);
    try {
      final payment =
          (await ref
                  .read(dioProvider)
                  .post<Map<String, dynamic>>(
                    '/me/services/wallet/topups',
                    queryParameters: {'venue': widget.venue},
                    data: {
                      'requestId': createRequestId(),
                      'amountRials': rials,
                    },
                  ))
              .data!;
      await load();
      await openPayment(payment);
    } catch (error) {
      if (mounted) showServiceMessage(context, mapException(error).message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> verify(Map<String, dynamic> payment) async {
    setState(() => busy = true);
    try {
      final result =
          (await ref
                  .read(dioProvider)
                  .post<Map<String, dynamic>>(
                    '/me/services/wallet/topups/${payment['publicId']}/verify',
                  ))
              .data!;
      await load();
      if (mounted)
        showServiceMessage(
          context,
          result['status'] == 'Paid'
              ? 'پرداخت تأیید و موجودی ثبت شد.'
              : '${translateServiceStatus(result['status'])}؛ هنوز شارژی ثبت نشده است.',
        );
    } catch (error) {
      if (mounted) showServiceMessage(context, mapException(error).message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('شارژ کیف پول با زرین‌پال'),
      actions: [
        IconButton(
          onPressed: busy ? null : load,
          icon: const Icon(Icons.refresh),
          tooltip: 'تازه‌سازی',
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (loading || busy) const LinearProgressIndicator(),
        if (error != null) ServiceFailure(error: error!, retry: load),
        if (config != null) ...[
          if (config!['useSandbox'] == true)
            const Card(
              child: ListTile(
                leading: Icon(Icons.science_outlined),
                title: Text('حالت آزمایشی زرین‌پال'),
                subtitle: Text(
                  'پول واقعی دریافت نمی‌شود. نتیجهٔ موفق به اعتبار هدیهٔ غیرقابل برداشت اضافه می‌شود.',
                ),
              ),
            ),
          if (config!['enabled'] != true ||
              config!['merchantConfigured'] != true)
            const Text('درگاه هنوز توسط مدیریت فعال نشده است.')
          else
            Form(
              key: form,
              child: Column(
                children: [
                  TextFormField(
                    controller: amount,
                    enabled: !busy,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'مبلغ به تومان',
                    ),
                    validator: (value) {
                      final tomans = int.tryParse(
                        normalizeNumberInput(value ?? ''),
                      );
                      return tomans == null ||
                              tomans * 10 <
                                  (config!['minimumAmountRials'] as num) ||
                              tomans * 10 >
                                  (config!['maximumAmountRials'] as num)
                          ? 'مبلغ مجاز: ${formatRialsAsTomans(config!['minimumAmountRials'])} تا ${formatRialsAsTomans(config!['maximumAmountRials'])}'
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : create,
                    child: const Text('پرداخت در زرین‌پال'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 28),
          Text('آخرین شارژها', style: Theme.of(context).textTheme.titleLarge),
          const Text(
            'پس از برگشت از درگاه، نتیجه را اینجا بررسی کن. موجودی فقط پس از تأیید سرور ثبت می‌شود.',
          ),
          for (final payment in payments)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(formatRialsAsTomans(payment['amountRials'])),
                    Text(
                      '${payment['isSandbox'] == true ? 'آزمایشی' : 'واقعی'} · ${translateServiceStatus(payment['status'])}',
                    ),
                    Text(formatServiceDate(payment['createdAt'])),
                    if (payment['referenceId'] != null)
                      Text('شماره مرجع: ${payment['referenceId']}'),
                    if (payment['status'] != 'Paid')
                      Wrap(
                        spacing: 8,
                        children: [
                          if (payment['paymentUrl'] != null)
                            OutlinedButton(
                              onPressed: busy
                                  ? null
                                  : () => openPayment(payment),
                              child: const Text('ادامهٔ پرداخت'),
                            ),
                          TextButton(
                            onPressed: busy ? null : () => verify(payment),
                            child: const Text('بررسی پرداخت'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          if (payments.isEmpty && !loading)
            const Text('هنوز درخواست شارژی ثبت نشده است.'),
        ],
      ],
    ),
  );
}
