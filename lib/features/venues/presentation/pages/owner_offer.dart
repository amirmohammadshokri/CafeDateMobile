import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/providers/network_providers.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../../services/service_support.dart';

final ownerOfferProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) async =>
          ((await ref
                          .watch(dioProvider)
                          .get<List<dynamic>>('/me/services/venue/offers'))
                      .data ??
                  [])
              .cast<Map<String, dynamic>>(),
    );

class OwnerOffer extends ConsumerWidget {
  const OwnerOffer({super.key});
  Future<void> edit(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic>? offer,
  ) async {
    try {
      final dio = ref.read(dioProvider);
      final templates = (await dio.get<List<dynamic>>(
        '/me/services/offer-templates',
      )).data!;
      final venue = await ref.read(venueServiceProvider.future);
      if (!context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _OfferEditor(
            offer: offer,
            templates: templates.cast<Map<String, dynamic>>(),
            occasions: (venue['occasions'] as List)
                .cast<Map<String, dynamic>>(),
          ),
        ),
      );
      ref.invalidate(ownerOfferProvider);
    } catch (error) {
      if (context.mounted)
        showServiceMessage(context, mapException(error).message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'از الگوهای آماده شروع کن؛ شرایط و مزیت واقعی مکان خودت را وارد کن. پیش‌نویس‌ها تا فعال‌سازی به کاربران نمایش داده نمی‌شوند.',
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () => edit(context, ref, null),
        icon: const Icon(Icons.add),
        label: const Text('آفر جدید'),
      ),
      ref
          .watch(ownerOfferProvider)
          .when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => ServiceFailure(
              error: e,
              retry: () => ref.invalidate(ownerOfferProvider),
            ),
            data: (offers) => Column(
              children: [
                for (final offer in offers)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.card_giftcard_outlined),
                      title: Text(offer['title'] as String),
                      subtitle: Text(
                        '${offer['description'] ?? ''}\n${offer['isActive'] == true ? 'فعال' : 'پیش‌نویس / غیرفعال'}',
                      ),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => edit(context, ref, offer),
                    ),
                  ),
                if (offers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('هنوز آفری ثبت نشده است.'),
                  ),
              ],
            ),
          ),
    ],
  );
}

class _OfferEditor extends ConsumerStatefulWidget {
  const _OfferEditor({
    this.offer,
    required this.templates,
    required this.occasions,
  });
  final Map<String, dynamic>? offer;
  final List<Map<String, dynamic>> templates, occasions;
  @override
  ConsumerState<_OfferEditor> createState() => _OfferEditorState();
}

class _OfferEditorState extends ConsumerState<_OfferEditor> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(),
      description = TextEditingController(),
      percent = TextEditingController(),
      amount = TextEditingController(),
      minimum = TextEditingController(),
      maximum = TextEditingController(),
      visits = TextEditingController(),
      conditions = TextEditingController();
  String benefit = 'Description';
  String? occasionId, templateId;
  bool active = false, saving = false;
  Map<String, dynamic> get originalDetails =>
      widget.offer?['details'] as Map<String, dynamic>? ?? {};
  @override
  void initState() {
    super.initState();
    final offer = widget.offer;
    final details = originalDetails;
    title.text = offer?['title'] as String? ?? '';
    description.text = offer?['description'] as String? ?? '';
    visits.text = offer?['visitNumber']?.toString() ?? '';
    percent.text = details['discountPercent']?.toString() ?? '';
    amount.text = details['discountRials'] == null
        ? ''
        : '${(details['discountRials'] as num) / 10}';
    minimum.text = '${details['minGuests'] ?? 1}';
    maximum.text = details['maxGuests']?.toString() ?? '';
    conditions.text = details['conditions'] as String? ?? '';
    benefit = details['benefitType'] as String? ?? 'Description';
    occasionId = offer?['occasionPublicId'] as String?;
    templateId = offer?['templatePublicId'] as String?;
    active = offer?['isActive'] == true;
  }

  @override
  void dispose() {
    for (final controller in [
      title,
      description,
      percent,
      amount,
      minimum,
      maximum,
      visits,
      conditions,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void applyTemplate(String? id) {
    final template = widget.templates
        .where((t) => t['publicId'] == id)
        .firstOrNull;
    if (template == null) return;
    setState(() {
      templateId = id;
      title.text = template['title'] as String;
      description.text = template['description'] as String;
      benefit = template['benefitType'] as String;
    });
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      // Preserve advanced conditions configured by management when editing the simple app form.
      final data = <String, dynamic>{
        ...originalDetails,
        'offerPublicId': widget.offer?['publicId'],
        'occasionPublicId': occasionId,
        'templatePublicId': templateId,
        'title': title.text.trim(),
        'description': description.text.trim(),
        'visitNumber': int.tryParse(normalizeNumberInput(visits.text)),
        'benefitType': benefit,
        'discountPercent': benefit == 'Percent'
            ? int.tryParse(normalizeNumberInput(percent.text))
            : null,
        'discountRials': benefit == 'Amount'
            ? ((double.tryParse(normalizeNumberInput(amount.text)) ?? 0) * 10)
                  .round()
            : null,
        'minGuests': int.parse(normalizeNumberInput(minimum.text)),
        'maxGuests': int.tryParse(normalizeNumberInput(maximum.text)),
        'conditions': conditions.text.trim(),
        'isActive': active,
      };
      await ref.read(dioProvider).post('/me/services/venue/offers', data: data);
      ref.invalidate(ownerOfferProvider);
      if (mounted) {
        showServiceMessage(context, 'آفر ذخیره شد.');
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) showServiceMessage(context, mapException(error).message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget number(
    TextEditingController controller,
    String label, {
    bool required = false,
    int? max,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      enabled: !saving,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        if ((value ?? '').isEmpty)
          return required ? 'این مقدار لازم است.' : null;
        final n = num.tryParse(normalizeNumberInput(value!));
        return n == null || n <= 0 || max != null && n > max
            ? 'مقدار معتبر وارد کنید.'
            : null;
      },
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.offer == null ? 'آفر جدید' : 'ویرایش آفر'),
    ),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          DropdownButtonFormField<String>(
            initialValue: templateId,
            decoration: const InputDecoration(
              labelText: 'الگوی آماده (اختیاری)',
            ),
            items: [
              for (final template in widget.templates)
                DropdownMenuItem(
                  value: template['publicId'] as String,
                  child: Text(template['title'] as String),
                ),
            ],
            onChanged: saving ? null : applyTemplate,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: title,
            enabled: !saving,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'عنوان آفر'),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'عنوان را وارد کنید.' : null,
          ),
          TextFormField(
            controller: description,
            enabled: !saving,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'توضیح کوتاه'),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: occasionId,
            decoration: const InputDecoration(labelText: 'نوع برنامه'),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('همه برنامه‌ها'),
              ),
              for (final o in widget.occasions)
                DropdownMenuItem(
                  value: o['publicId'] as String,
                  child: Text(o['title'] as String),
                ),
            ],
            onChanged: saving ? null : (v) => setState(() => occasionId = v),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: benefit,
            decoration: const InputDecoration(labelText: 'نوع مزیت'),
            items: const [
              DropdownMenuItem(
                value: 'Description',
                child: Text('خدمات و شرایط ویژه'),
              ),
              DropdownMenuItem(value: 'Percent', child: Text('تخفیف درصدی')),
              DropdownMenuItem(value: 'Amount', child: Text('تخفیف مبلغی')),
              DropdownMenuItem(
                value: 'Gift',
                child: Text('پذیرایی یا خدمت هدیه'),
              ),
            ],
            onChanged: saving ? null : (v) => setState(() => benefit = v!),
          ),
          const SizedBox(height: 16),
          if (benefit == 'Percent')
            number(percent, 'درصد تخفیف', required: true, max: 100),
          if (benefit == 'Amount')
            number(amount, 'مبلغ تخفیف به تومان', required: true),
          number(minimum, 'حداقل تعداد نفرات', required: true, max: 10000),
          number(maximum, 'حداکثر تعداد نفرات (اختیاری)', max: 10000),
          number(visits, 'شماره مراجعه (اختیاری)'),
          TextFormField(
            controller: conditions,
            enabled: !saving,
            maxLength: 1000,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'شرایط استفاده'),
          ),
          SwitchListTile(
            title: const Text('فعال‌سازی آفر'),
            subtitle: const Text(
              'آفر تنها پس از تأیید هویت مکان قابل نمایش عمومی است.',
            ),
            value: active,
            onChanged: saving ? null : (v) => setState(() => active = v),
          ),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'در حال ذخیره…' : 'ذخیره آفر'),
          ),
        ],
      ),
    ),
  );
}
