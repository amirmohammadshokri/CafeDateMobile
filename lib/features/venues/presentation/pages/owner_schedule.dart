import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../../../../app/providers/network_providers.dart';
import '../../../../shared/presentation/widgets/persian_date_field.dart';

final ownerScheduleProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) async =>
      (await ref
              .watch(dioProvider)
              .get<Map<String, dynamic>>('/me/appointment-place/schedule'))
          .data!,
);

class OwnerSchedule extends ConsumerWidget {
  const OwnerSchedule({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(ownerScheduleProvider)
      .when(
        loading: () => const LinearProgressIndicator(),
        error: (_, _) => TextButton(
          onPressed: () => ref.invalidate(ownerScheduleProvider),
          child: const Text('دریافت برنامه تعطیلی؛ تلاش دوباره'),
        ),
        data: (data) => _ScheduleForm(data: data),
      );
}

class _ScheduleForm extends ConsumerStatefulWidget {
  const _ScheduleForm({required this.data});
  final Map<String, dynamic> data;
  @override
  ConsumerState<_ScheduleForm> createState() => _ScheduleFormState();
}

class _ScheduleFormState extends ConsumerState<_ScheduleForm> {
  late final days = (widget.data['weeklyClosedDays'] as List)
      .cast<int>()
      .toSet();
  late final overrides = {
    for (final entry
        in (widget.data['dateOverrides'] as List).cast<Map<String, dynamic>>())
      entry['date'] as String: entry['isClosed'] as bool,
  };
  bool saving = false;
  String? error;
  Future<void> addDate() async {
    final today = Jalali.now();
    final date = await showPersianDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: Jalali(today.year + 3, 12, 29),
    );
    if (date != null && mounted)
      setState(
        () => overrides[date.toDateTime().toIso8601String().substring(0, 10)] =
            true,
      );
  }

  Future<void> save() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref
          .read(dioProvider)
          .put(
            '/me/appointment-place/schedule',
            data: {
              'weeklyClosedDays': days.toList()..sort(),
              'dateOverrides': [
                for (final date in overrides.keys.toList()..sort())
                  {'date': date, 'isClosed': overrides[date]},
              ],
            },
          );
      ref.invalidate(ownerScheduleProvider);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('برنامه تعطیلی ذخیره شد')));
    } catch (_) {
      if (mounted)
        setState(
          () => error = 'ذخیره انجام نشد؛ تاریخ‌ها و اتصال را بررسی کنید.',
        );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'برنامه کاری مکان',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      const Text(
        'روزهای تعطیل هفتگی و استثناهای تقویم را مشخص کنید. زمان‌ها به وقت ایران هستند.',
      ),
      const SizedBox(height: 20),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'تعطیلی هفتگی',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final day in const [6, 0, 1, 2, 3, 4, 5])
                    FilterChip(
                      label: Text(
                        const {
                          6: 'شنبه',
                          0: 'یکشنبه',
                          1: 'دوشنبه',
                          2: 'سه‌شنبه',
                          3: 'چهارشنبه',
                          4: 'پنجشنبه',
                          5: 'جمعه',
                        }[day]!,
                      ),
                      selected: days.contains(day),
                      onSelected: saving
                          ? null
                          : (value) => setState(
                              () => value ? days.add(day) : days.remove(day),
                            ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'استثناهای تاریخ',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      const Text(
        'برای یک تعطیلی خاص، «بسته» را روشن کنید؛ برای بازبودن در یک روز تعطیل هفتگی، آن را خاموش کنید.',
      ),
      for (final date in overrides.keys.toList()..sort())
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: Text(formatPersianDate(DateTime.parse(date))),
                subtitle: Text('$date • ${overrides[date]! ? 'بسته' : 'باز'}'),
                value: overrides[date]!,
                onChanged: saving
                    ? null
                    : (value) => setState(() => overrides[date] = value),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: saving
                      ? null
                      : () => setState(() => overrides.remove(date)),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('حذف استثنا'),
                ),
              ),
            ],
          ),
        ),
      OutlinedButton.icon(
        onPressed: saving ? null : addDate,
        icon: const Icon(Icons.event_outlined),
        label: const Text('افزودن تاریخ'),
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: saving ? null : save,
        child: Text(saving ? 'در حال ذخیره…' : 'ذخیره برنامه'),
      ),
      if (error != null)
        Text(
          error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
    ],
  );
}
