import 'reservation_counter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers/network_providers.dart';
import '../../core/network/error_mapping/map_exception.dart';
import '../../shared/presentation/widgets/persian_date_field.dart';
import 'service_support.dart';

class BookingPage extends ConsumerStatefulWidget {
  const BookingPage({
    super.key,
    required this.placeId,
    required this.placeTitle,
    this.offerId,
  });
  final String placeId, placeTitle;
  final String? offerId;
  @override
  ConsumerState<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends ConsumerState<BookingPage> {
  final form = GlobalKey<FormState>();
  final guests = TextEditingController(text: '2'),
      note = TextEditingController();
  Map<String, dynamic>? options;
  Object? error;
  bool busy = false, loading = true;
  String? occasion;
  DateTime? day;
  TimeOfDay start = const TimeOfDay(hour: 18, minute: 0),
      end = const TimeOfDay(hour: 20, minute: 0);
  final id = createRequestId();
  bool submitted = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    guests.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final r = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>(
            '/appointment-places/${widget.placeId}/booking-options',
          );
      if (mounted)
        setState(() {
          options = r.data;
          error = null;
        });
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String time(TimeOfDay t) =>
      '${formatPersianNumber(t.hour.toString().padLeft(2, '0'))}:${formatPersianNumber(t.minute.toString().padLeft(2, '0'))}';
  DateTime utc(TimeOfDay t) => DateTime.utc(
    day!.year,
    day!.month,
    day!.day,
    t.hour,
    t.minute,
  ).subtract(const Duration(hours: 3, minutes: 30));
  Future<void> chooseTime(bool first) async {
    final t = await showTimePicker(
      context: context,
      initialTime: first ? start : end,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t != null && mounted)
      setState(() {
        if (first) {
          start = t;
        } else {
          end = t;
        }
      });
  }

  Future<void> submit() async {
    if (busy || submitted || !form.currentState!.validate()) return;
    if (day == null ||
        !utc(end).isAfter(utc(start)) ||
        !utc(start).isAfter(DateTime.now().toUtc())) {
      showServiceMessage(
        context,
        'تاریخ آینده و ساعت پایان بعد از شروع انتخاب کنید.',
      );
      return;
    }
    setState(() => busy = true);
    try {
      await ref
          .read(dioProvider)
          .post(
            '/me/services/reservations',
            data: {
              'requestId': id,
              'placePublicId': widget.placeId,
              'occasionPublicId': occasion,
              'guests': int.parse(normalizeNumberInput(guests.text)),
              'startsAt': utc(start).toIso8601String(),
              'endsAt': utc(end).toIso8601String(),
              'note': note.text.trim().isEmpty ? null : note.text.trim(),
              'offerPublicId': widget.offerId,
            },
          );
      submitted = true;
      ref.invalidate(reservationCountsProvider(false));
      if (mounted) {
        showServiceMessage(
          context,
          'درخواست ثبت شد؛ تأیید مکان را در بخش درخواست‌ها دنبال کنید.',
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showServiceMessage(context, mapException(e).message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('درخواست برای ${widget.placeTitle}')),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : error != null
        ? ServiceFailure(error: error!, retry: load)
        : options!['acceptsBookings'] != true
        ? const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('این مکان فعلاً درخواست رزرو دریافت نمی‌کند.'),
            ),
          )
        : Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text(
                  'درخواست شما پس از بررسی ظرفیت و ساعت کاری برای مکان ارسال می‌شود. رزرو پس از تأیید مکان قطعی می‌شود.',
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'نوع برنامه'),
                  items: [
                    for (final o in options!['occasions'] as List)
                      DropdownMenuItem(
                        value: o['publicId'] as String,
                        child: Text(o['title'] as String),
                      ),
                  ],
                  onChanged: busy ? null : (v) => occasion = v,
                  validator: (v) =>
                      v == null ? 'نوع برنامه را انتخاب کنید.' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: guests,
                  enabled: !busy,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'تعداد نفرات',
                    helperText:
                        'ظرفیت اعلامی: ${formatPersianNumber(options!['capacity'])} نفر',
                  ),
                  validator: (v) {
                    final n = int.tryParse(normalizeNumberInput(v ?? ''));
                    return n == null ||
                            n < 1 ||
                            n > (options!['capacity'] as int? ?? 10000)
                        ? 'تعداد نفرات معتبر وارد کنید.'
                        : null;
                  },
                ),
                const SizedBox(height: 20),
                const Text('تاریخ برنامه'),
                PersianDateField(
                  value: day,
                  enabled: !busy,
                  onChanged: (d) => setState(() => day = d),
                ),
                const Text('همه ساعت‌ها به وقت تهران هستند.'),
                ListTile(
                  title: const Text('ساعت شروع'),
                  trailing: Text(time(start)),
                  onTap: busy ? null : () => chooseTime(true),
                ),
                ListTile(
                  title: const Text('ساعت پایان'),
                  trailing: Text(time(end)),
                  onTap: busy ? null : () => chooseTime(false),
                ),
                TextFormField(
                  controller: note,
                  enabled: !busy,
                  maxLength: 1000,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'توضیحات برنامه (اختیاری)',
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: busy ? null : submit,
                  child: Text(busy ? 'در حال ثبت…' : 'ثبت درخواست'),
                ),
              ],
            ),
          ),
  );
}
