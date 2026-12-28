import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

String formatPersianDate(DateTime value) {
  final f = Jalali.fromDateTime(value).formatter;
  return '${f.yyyy}/${f.mm}/${f.dd}'.replaceAllMapped(
    RegExp(r'[0-9]'),
    (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)],
  );
}

String _digits(String value) {
  var result = value;
  for (var i = 0; i < 10; i++) {
    result = result
        .replaceAll('۰۱۲۳۴۵۶۷۸۹'[i], '$i')
        .replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
  }
  return result;
}

class PersianDateField extends StatefulWidget {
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
  State<PersianDateField> createState() => _PersianDateFieldState();
}

class _PersianDateFieldState extends State<PersianDateField> {
  final year = TextEditingController(),
      month = TextEditingController(),
      day = TextEditingController();
  bool persian = true;
  DateTime? emitted;
  @override
  void initState() {
    super.initState();
    fill(widget.value);
  }

  @override
  void didUpdateWidget(covariant PersianDateField old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value && widget.value != emitted)
      fill(widget.value);
  }

  void fill(DateTime? date) {
    if (date == null) {
      year.clear();
      month.clear();
      day.clear();
      return;
    }
    final j = Jalali.fromDateTime(date);
    year.text = '${persian ? j.year : date.year}';
    month.text = '${persian ? j.month : date.month}'.padLeft(2, '0');
    day.text = '${persian ? j.day : date.day}'.padLeft(2, '0');
  }

  DateTime? parsed() {
    try {
      final y = int.parse(_digits(year.text)),
          m = int.parse(_digits(month.text)),
          d = int.parse(_digits(day.text));
      if (y < 1 || m < 1 || m > 12 || d < 1 || d > 31) return null;
      DateTime value;
      if (persian) {
        final j = Jalali(y, m, d);

        value = j.toDateTime();
        final check = Jalali.fromDateTime(value);
        if (check.year != y || check.month != m || check.day != d) return null;
      } else {
        value = DateTime(y, m, d);
        if (value.year != y || value.month != m || value.day != d) return null;
      }
      if (value.isBefore(DateTime(1900)) ||
          value.isAfter(DateUtils.dateOnly(DateTime.now())))
        return null;
      return value;
    } catch (_) {
      return null;
    }
  }

  void change(String _) {
    setState(() {});
    final value = parsed();
    if (value != null) {
      emitted = value;
      widget.onChanged(value);
    }
  }

  @override
  void dispose() {
    year.dispose();
    month.dispose();
    day.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = parsed();
    return FormField<DateTime>(
      validator: (_) => parsed() == null
          ? 'سال، ماه و روز معتبر وارد کنید؛ تاریخ تولد نباید در آینده باشد.'
          : null,
      builder: (state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'تاریخ تولد',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('شمسی')),
              ButtonSegment(value: false, label: Text('میلادی')),
            ],
            selected: {persian},
            onSelectionChanged: !widget.enabled
                ? null
                : (selection) => setState(() {
                    final current = parsed() ?? widget.value;
                    persian = selection.first;
                    fill(current);
                  }),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final entry in [
                (year, 'سال', 4),
                (month, 'ماه', 2),
                (day, 'روز', 2),
              ]) ...[
                Expanded(
                  flex: entry.$2 == 'سال' ? 2 : 1,
                  child: TextFormField(
                    controller: entry.$1,
                    enabled: widget.enabled,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    maxLength: entry.$3,
                    decoration: InputDecoration(
                      labelText: entry.$2,
                      counterText: '',
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
                    ],
                    onChanged: change,
                  ),
                ),
                if (entry.$2 != 'روز') const SizedBox(width: 10),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (value != null)
            Text(
              persian
                  ? 'معادل میلادی: ${value.year}/${value.month.toString().padLeft(2, '0')}/${value.day.toString().padLeft(2, '0')}'
                  : 'معادل شمسی: ${formatPersianDate(value)}',
            ),
          if (state.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                state.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
