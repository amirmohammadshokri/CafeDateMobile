import '../../core/network/error_mapping/map_exception.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers/network_providers.dart';
import 'service_support.dart';

class ServicePreferencesPage extends ConsumerStatefulWidget {
  const ServicePreferencesPage({super.key});
  @override
  ConsumerState<ServicePreferencesPage> createState() =>
      _ServicePreferencesPageState();
}

class _ServicePreferencesPageState
    extends ConsumerState<ServicePreferencesPage> {
  bool busy = false;
  Future<void> save(bool discovery) async {
    setState(() => busy = true);
    try {
      await ref
          .read(dioProvider)
          .put(
            '/me/services/preferences',
            data: {'discoveryEnabled': discovery, 'venueSearchEnabled': true},
          );
      ref.invalidate(servicePreferencesProvider);
      if (mounted) {
        showServiceMessage(context, 'مسیر خدمات ذخیره شد.');
        context.go(discovery ? '/setup-check' : '/home?section=venues');
      }
    } catch (e) {
      if (mounted) showServiceMessage(context, mapException(e).message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading:
          ref
              .watch(servicePreferencesProvider)
              .asData
              ?.value['hasSelectedServices'] ==
          true,
      title: const Text('هدف من از کافه‌دیت'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'اول بگو دنبال چی هستی؟',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        const Text(
          'قبل از گرفتن مشخصاتت، مسیر مناسب را انتخاب کن. بعداً از حساب من می‌توانی آن را تغییر بدهی.',
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.storefront_outlined, size: 42),
                const Text('دنبال یک مکان مناسب هستم'),
                const Text(
                  'برای تولد، جلسه کاری، جشن و دورهمی؛ پروفایل آشنایی لازم نیست و در کشف افراد نمایش داده نمی‌شوی.',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: busy ? null : () => save(false),
                  child: const Text('انتخاب مسیر مکان‌ها'),
                ),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.favorite_outline, size: 42),
                const Text('دنبال آشنایی با افراد هستم'),
                const Text(
                  'اول افراد را با فیلترهای آشنایی پیدا کن؛ سپس مکان و آفر مناسب قرارت را جداگانه انتخاب کن.',
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: busy ? null : () => save(true),
                  child: const Text('انتخاب مسیر آشنایی'),
                ),
              ],
            ),
          ),
        ),
        if (busy) const LinearProgressIndicator(),
      ],
    ),
  );
}
