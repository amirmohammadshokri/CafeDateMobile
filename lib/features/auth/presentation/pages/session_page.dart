import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/failures/app_failure.dart';
import '../../../../shared/presentation/widgets/failure_banner.dart';
import '../controllers/auth_controller.dart';

class SessionPage extends ConsumerWidget {
  const SessionPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: auth.when(
            data: (_) => const CircularProgressIndicator(),
            loading: () => const CircularProgressIndicator(),
            error: (error, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FailureBanner(
                  failure: error is AppFailure
                      ? error
                      : const AppFailure(
                          FailureKind.unknown,
                          'بازیابی حساب ممکن نشد.',
                        ),
                ),
                FilledButton(
                  onPressed: () {
                    ref.invalidate(authControllerProvider);
                  },
                  child: const Text('تلاش دوباره'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
