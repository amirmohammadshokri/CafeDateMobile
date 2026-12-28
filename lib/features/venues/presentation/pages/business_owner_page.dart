import '../../../auth/presentation/controllers/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/providers/network_providers.dart';

final businessOwnerProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(
    authControllerProvider.select(
      (state) => state.asData?.value.user?.publicId,
    ),
  );
  return (await ref
          .watch(dioProvider)
          .get<Map<String, dynamic>>('/me/business-owner'))
      .data!;
});

class BusinessOwnerPage extends ConsumerWidget {
  const BusinessOwnerPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: const Text('مشخصات مسئول مکان'),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.go('/home'),
      ),
    ),
    body: ref
        .watch(businessOwnerProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(businessOwnerProvider),
              child: const Text('دریافت اطلاعات ناموفق بود؛ تلاش دوباره'),
            ),
          ),
          data: (data) => _ContactForm(data: data),
        ),
  );
}

class _ContactForm extends ConsumerStatefulWidget {
  const _ContactForm({required this.data});
  final Map<String, dynamic> data;
  @override
  ConsumerState<_ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends ConsumerState<_ContactForm> {
  final form = GlobalKey<FormState>();
  late final first = TextEditingController(
    text: widget.data['firstName'] as String?,
  );
  late final last = TextEditingController(
    text: widget.data['lastName'] as String?,
  );
  bool saving = false;
  String? failure;
  @override
  void dispose() {
    first.dispose();
    last.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      saving = true;
      failure = null;
    });
    try {
      await ref
          .read(dioProvider)
          .put(
            '/me/business-owner',
            data: {
              'firstName': first.text.trim(),
              'lastName': last.text.trim(),
            },
          );
      ref.invalidate(businessOwnerProvider);
      if (mounted) context.go('/setup-check');
    } catch (_) {
      if (mounted)
        setState(() => failure = 'ذخیره انجام نشد؛ دوباره تلاش کنید.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.badge_outlined, size: 48),
          const SizedBox(height: 16),
          const Text(
            'برای اینکه بدانیم مسئول این کسب‌وکار کیست، نام و نام خانوادگی خودتان را وارد کنید.',
          ),
          const SizedBox(height: 24),
          Form(
            key: form,
            child: Column(
              children: [
                TextFormField(
                  controller: first,
                  maxLength: 80,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'نام صاحب یا مسئول مکان',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'نام را وارد کنید' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: last,
                  maxLength: 80,
                  enabled: !saving,
                  decoration: const InputDecoration(labelText: 'نام خانوادگی'),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'نام خانوادگی را وارد کنید'
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.phone_android),
            title: const Text('شماره تماس حساب'),
            subtitle: Text(
              widget.data['phoneNumber'] as String? ?? 'ثبت نشده',
              textDirection: TextDirection.ltr,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'در حال ذخیره…' : 'ذخیره و ادامه'),
          ),
          if (failure != null)
            Text(
              failure!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
  );
}
