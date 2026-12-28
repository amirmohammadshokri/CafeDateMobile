import 'package:flutter/material.dart';

class ApproximateDistance extends StatelessWidget {
  const ApproximateDistance({super.key, required this.km, this.beyond = false});
  final num km;
  final bool beyond;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.near_me_outlined, size: 16),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          '${km == 0 ? 'کمتر از ۱۰۰ متر' : 'حدود ${_persian(km.toString().replaceAll(RegExp(r"\.0$"), ""))} کیلومتر'}${beyond ? ' • بازه دورتر' : ''}',
          style: const TextStyle(fontSize: 12),
        ),
      ),
    ],
  );
}

String _persian(String text) => text
    .replaceAll('.', '٫')
    .replaceAllMapped(
      RegExp('[0-9]'),
      (match) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(match[0]!)],
    );
