import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../app/providers/network_providers.dart';
import '../../core/network/error_mapping/map_exception.dart';
import 'service_support.dart';

class VenueServicesPage extends ConsumerWidget {
  const VenueServicesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('هویت و پذیرش مکان')),
    body: ref
        .watch(venueServiceProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ServiceFailure(
            error: e,
            retry: () => ref.invalidate(venueServiceProvider),
          ),
          data: (d) => _VenueServicesForm(data: d),
        ),
  );
}

class _VenueServicesForm extends ConsumerStatefulWidget {
  const _VenueServicesForm({required this.data});
  final Map<String, dynamic> data;
  @override
  ConsumerState<_VenueServicesForm> createState() => _VenueServicesFormState();
}

class _VenueServicesFormState extends ConsumerState<_VenueServicesForm> {
  final form = GlobalKey<FormState>();
  late final capacity = TextEditingController(
    text: widget.data['settings']['capacity']?.toString() ?? '',
  );
  late bool accepts = widget.data['settings']['acceptsBookings'] == true;
  late final enabled = <String>{
    for (final o in widget.data['occasions'] as List)
      if (o['isEnabled'] == true) o['publicId'] as String,
  };
  bool busy = false;
  String kind = 'NationalId';
  @override
  void dispose() {
    capacity.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await ref
          .read(dioProvider)
          .put(
            '/me/services/venue/settings',
            data: {
              'capacity': capacity.text.trim().isEmpty
                  ? null
                  : int.parse(normalizeNumberInput(capacity.text)),
              'acceptsBookings': accepts,
              'occasionPublicIds': enabled.toList(),
            },
          );
      ref.invalidate(venueServiceProvider);
      if (mounted) showServiceMessage(context, 'تنظیمات پذیرش ذخیره شد.');
    } catch (e) {
      if (mounted) showServiceMessage(context, mapException(e).message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> upload(ImageSource source) async {
    setState(() => busy = true);
    try {
      final file = await ImagePicker().pickImage(source: source);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) throw Exception('large');
      final isPng = bytes.length > 4 && bytes[0] == 137 && bytes[1] == 80;
      final isJpeg = bytes.length > 2 && bytes[0] == 255 && bytes[1] == 216;
      if (!isPng && !isJpeg) {
        if (mounted)
          showServiceMessage(context, 'فقط تصویر JPG یا PNG انتخاب کنید.');
        return;
      }
      final data = FormData.fromMap({
        'kind': kind,
        'file': MultipartFile.fromBytes(
          bytes,
          filename: isPng ? 'document.png' : 'document.jpg',
          contentType: DioMediaType('image', isPng ? 'png' : 'jpeg'),
        ),
      });
      await ref
          .read(dioProvider)
          .post('/me/services/venue/documents', data: data);
      ref.invalidate(venueServiceProvider);
      if (mounted)
        showServiceMessage(
          context,
          'مدرک ارسال شد؛ مکان در انتظار بررسی مدیریت است.',
        );
    } catch (e) {
      if (mounted)
        showServiceMessage(
          context,
          e.toString().contains('large')
              ? 'حجم تصویر باید حداکثر ۵ مگابایت باشد.'
              : mapException(e).message,
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> preview(Map<String, dynamic> doc) async {
    setState(() => busy = true);
    try {
      final r = await ref
          .read(dioProvider)
          .get<List<int>>(
            '/me/services/venue/documents/${doc['publicId']}',
            options: Options(responseType: ResponseType.bytes),
          );
      if (!mounted) return;
      if (r.headers.value('content-type')?.startsWith('image/') != true) {
        showServiceMessage(context, 'این مدرک در پنل مدیریت قابل بررسی است.');
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (c) => Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: InteractiveViewer(
                  child: Image.memory(Uint8List.fromList(r.data!)),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('بستن'),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) showServiceMessage(context, mapException(e).message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.data['settings'] as Map<String, dynamic>;
    final approved =
        settings['reviewStatus'] == 'Approved' && settings['isEnabled'] == true;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: ListTile(
            leading: Icon(
              approved ? Icons.verified_outlined : Icons.pending_actions,
            ),
            title: Text(
              approved
                  ? 'هویت مکان تأیید شده'
                  : translateServiceStatus(settings['reviewStatus']),
            ),
            subtitle: Text(
              '${settings['reviewReason'] ?? 'برای نمایش عمومی مکان، مدارک را ارسال و منتظر تأیید مدیریت بمانید.'}\nپلن پایه مکان: رایگان',
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'مدارک مسئول و کسب‌وکار',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const Text(
          'کارت ملی مسئول مکان و جواز کسب یا قرارداد لازم است. تصاویر خصوصی هستند و فقط شما و مدیریت به آن‌ها دسترسی دارید.',
        ),
        for (final doc
            in (widget.data['documents'] as List).cast<Map<String, dynamic>>())
          ListTile(
            title: Text(translateServiceStatus(doc['kind'])),
            subtitle: Text(formatServiceDate(doc['createdAt'])),
            trailing: IconButton(
              onPressed: busy ? null : () => preview(doc),
              icon: const Icon(Icons.visibility_outlined),
              tooltip: 'مشاهده مدرک',
            ),
          ),
        DropdownButtonFormField<String>(
          initialValue: kind,
          decoration: const InputDecoration(labelText: 'نوع مدرک'),
          items: const [
            DropdownMenuItem(
              value: 'NationalId',
              child: Text('کارت ملی مسئول مکان'),
            ),
            DropdownMenuItem(value: 'License', child: Text('جواز کسب')),
            DropdownMenuItem(value: 'Contract', child: Text('قرارداد')),
          ],
          onChanged: busy ? null : (v) => setState(() => kind = v!),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          children: [
            OutlinedButton.icon(
              onPressed: busy ? null : () => upload(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('انتخاب تصویر'),
            ),
            OutlinedButton.icon(
              onPressed: busy ? null : () => upload(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('عکس گرفتن'),
            ),
          ],
        ),
        const Text(
          'JPG یا PNG، حداکثر ۵ مگابایت. ارسال مدرک جدید، وضعیت مکان را به بررسی مجدد می‌برد.',
        ),
        const SizedBox(height: 28),
        Text('پذیرش و ظرفیت', style: Theme.of(context).textTheme.titleLarge),
        Form(
          key: form,
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('دریافت درخواست رزرو'),
                subtitle: const Text(
                  'پذیرش رزرو پس از تأیید مدیریت و تعیین ساعت کاری ممکن می‌شود.',
                ),
                value: accepts,
                onChanged: busy ? null : (v) => setState(() => accepts = v),
              ),
              TextFormField(
                controller: capacity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'ظرفیت پذیرش هم‌زمان (نفر)',
                ),
                validator: (v) {
                  if (!accepts && (v ?? '').isEmpty) return null;
                  final n = int.tryParse(normalizeNumberInput(v ?? ''));
                  return n == null || n < 1 || n > 10000
                      ? 'ظرفیت بین ۱ تا ۱۰۰۰۰ نفر وارد کنید.'
                      : null;
                },
              ),
              const SizedBox(height: 16),
              for (final o
                  in (widget.data['occasions'] as List)
                      .cast<Map<String, dynamic>>())
                CheckboxListTile(
                  title: Text(o['title'] as String),
                  subtitle: Text(o['description'] as String),
                  value: enabled.contains(o['publicId']),
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          if (v == true) {
                            enabled.add(o['publicId'] as String);
                          } else {
                            enabled.remove(o['publicId']);
                          }
                        }),
                ),
              FilledButton(
                onPressed: busy ? null : save,
                child: const Text('ذخیره تنظیمات پذیرش'),
              ),
            ],
          ),
        ),
        if (busy) const LinearProgressIndicator(),
      ],
    );
  }
}
