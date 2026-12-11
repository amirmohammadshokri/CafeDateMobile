import 'package:flutter/material.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

String formatPersianDate(DateTime value) {
  final f = Jalali.fromDateTime(value).formatter;
  return '${f.yyyy}/${f.mm}/${f.dd}'.replaceAllMapped(
    RegExp(r'[0-9]'),
    (match) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(match[0]!)],
  );
}

class PersianDateField extends StatelessWidget {
  const PersianDateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final bool enabled;
  @override
  Widget build(BuildContext context) => ListTile(
    title: const Text('تاریخ تولد (شمسی)'),
    subtitle: Text(value == null ? 'انتخاب کنید' : formatPersianDate(value!)),
    trailing: const Icon(Icons.calendar_month_outlined),
    onTap: !enabled
        ? null
        : () async {
            final today = DateUtils.dateOnly(DateTime.now());
            final first = DateTime(1900);
            var initial = value ?? DateTime(2000);
            if (initial.isBefore(first)) initial = first;
            if (initial.isAfter(today)) initial = today;
            final date = await showPersianDatePicker(
              context: context,
              initialDate: Jalali.fromDateTime(initial),
              firstDate: Jalali.fromDateTime(first),
              lastDate: Jalali.fromDateTime(today),
              helpText: 'انتخاب تاریخ تولد',
              confirmText: 'تأیید',
              cancelText: 'انصراف',
            );
            if (date != null) onChanged(date.toDateTime());
          },
  );
}
