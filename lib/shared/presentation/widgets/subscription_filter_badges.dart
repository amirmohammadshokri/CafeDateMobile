import 'package:flutter/material.dart';

class SubscriptionFilterBadges extends StatelessWidget {
  const SubscriptionFilterBadges({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final int? value;
  final ValueChanged<int?> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('نشان اشتراک'),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final item in const <int?, String>{
            null: 'همه',
            1: 'رایگان',
            2: 'پلاس',
            3: 'پرو',
          }.entries)
            ChoiceChip(
              avatar: Icon(
                item.key == null
                    ? Icons.people_outline
                    : Icons.workspace_premium_outlined,
                size: 18,
                color: item.key == 3
                    ? const Color(0xFFFFC107)
                    : item.key == 2
                    ? const Color(0xFFCE93D8)
                    : null,
              ),
              label: Text(item.value),
              selected: value == item.key,
              onSelected: (_) => onChanged(item.key),
            ),
        ],
      ),
      const SizedBox(height: 16),
    ],
  );
}
