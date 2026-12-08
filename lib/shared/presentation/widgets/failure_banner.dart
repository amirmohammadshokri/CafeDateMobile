import 'package:flutter/material.dart';
import '../../../core/domain/failures/app_failure.dart';

class FailureBanner extends StatelessWidget {
  const FailureBanner({super.key, required this.failure});
  final AppFailure? failure;
  @override
  Widget build(BuildContext context) {
    if (failure == null) {
      return const SizedBox.shrink();
    }
    final details = failure!.fields.values
        .expand((values) => values)
        .join('\n');
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.errorContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            details.isEmpty
                ? failure!.message
                : '${failure!.message}\n$details',
          ),
        ),
      ),
    );
  }
}
