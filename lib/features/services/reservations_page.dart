import 'reservation_counter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers/network_providers.dart';
import '../../core/network/error_mapping/map_exception.dart';
import 'service_support.dart';

class ReservationsPage extends StatelessWidget {
  const ReservationsPage({super.key, required this.venue});
  final bool venue;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(venue ? 'درخواست‌های مکان' : 'درخواست‌های من')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: ReservationsList(venue: venue),
    ),
  );
}

class ReservationsList extends ConsumerStatefulWidget {
  const ReservationsList({super.key, required this.venue});
  final bool venue;
  @override
  ConsumerState<ReservationsList> createState() => _ReservationsListState();
}

class _ReservationsListState extends ConsumerState<ReservationsList> {
  List<Map<String, dynamic>> rows = [];
  Object? error;
  bool loading = true, busy = false;
  int skip = 0, total = 0;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    ref.invalidate(reservationCountsProvider(widget.venue));
    setState(() => loading = true);
    try {
      final r =
          (await ref
                  .read(dioProvider)
                  .get<Map<String, dynamic>>(
                    '/me/services/reservations',
                    queryParameters: {
                      'venue': widget.venue,
                      'skip': skip,
                      'take': 20,
                    },
                  ))
              .data!;
      if (mounted)
        setState(() {
          rows = (r['items'] as List).cast<Map<String, dynamic>>();
          total = r['totalCount'] as int;
          error = null;
        });
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> decide(Map<String, dynamic> row, String status) async {
    if (busy) return;
    final reason = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(translateServiceStatus(status)),
        content: TextField(
          controller: reason,
          maxLength: 500,
          decoration: const InputDecoration(labelText: 'توضیح (اختیاری)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('ثبت تصمیم'),
          ),
        ],
      ),
    );
    final text = reason.text.trim();
    reason.dispose();
    if (accepted != true || !mounted) return;
    setState(() => busy = true);
    try {
      await ref
          .read(dioProvider)
          .patch(
            '/me/services/reservations/${row['publicId']}',
            queryParameters: {'venue': widget.venue},
            data: {'status': status, 'reason': text.isEmpty ? null : text},
          );
      await load();
      if (mounted) showServiceMessage(context, 'وضعیت درخواست ذخیره شد.');
    } catch (e) {
      if (mounted) showServiceMessage(context, mapException(e).message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              widget.venue ? 'درخواست‌های کاربران' : 'درخواست‌های رزرو من',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton(
            onPressed: loading ? null : load,
            icon: const Icon(Icons.refresh),
            tooltip: 'تازه‌سازی',
          ),
        ],
      ),
      const Text('درخواست تا زمان تأیید مکان، رزرو قطعی نیست.'),
      if (loading || busy) const LinearProgressIndicator(),
      if (error != null) ServiceFailure(error: error!, retry: load),
      if (!loading && error == null && rows.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text('درخواستی ثبت نشده است.'),
        ),
      for (final row in rows)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${row['placeTitle']} — ${row['occasionTitle']}'),
                Text(
                  '${formatPersianNumber(row['guests'])} نفر · ${translateServiceStatus(row['status'])}',
                ),
                if (widget.venue) Text('ثبت‌کننده: ${row['userName']}'),
                Text('شروع: ${formatServiceDate(row['startsAt'])}'),
                Text('پایان: ${formatServiceDate(row['endsAt'])}'),
                if (row['note'] != null) Text(row['note'] as String),
                if (row['decisionReason'] != null)
                  Text(row['decisionReason'] as String),
                Wrap(
                  spacing: 8,
                  children: [
                    if (widget.venue && row['status'] == 'Requested') ...[
                      FilledButton(
                        onPressed: busy ? null : () => decide(row, 'Confirmed'),
                        child: const Text('تأیید'),
                      ),
                      OutlinedButton(
                        onPressed: busy ? null : () => decide(row, 'Declined'),
                        child: const Text('رد درخواست'),
                      ),
                    ],
                    if (['Requested', 'Confirmed'].contains(row['status']))
                      TextButton(
                        onPressed: busy ? null : () => decide(row, 'Cancelled'),
                        child: const Text('لغو درخواست'),
                      ),
                    if (widget.venue &&
                        row['status'] == 'Confirmed' &&
                        (DateTime.tryParse(
                              '${row['endsAt']}',
                            )?.isBefore(DateTime.now()) ??
                            false))
                      FilledButton(
                        onPressed: busy ? null : () => decide(row, 'Completed'),
                        child: const Text('ثبت انجام‌شدن'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: skip == 0 || loading
                ? null
                : () {
                    skip -= 20;
                    load();
                  },
            child: const Text('قبلی'),
          ),
          Text(formatPersianNumber(total)),
          TextButton(
            onPressed: skip + 20 >= total || loading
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
  );
}
