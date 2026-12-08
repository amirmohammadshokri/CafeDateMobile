import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../../shared/presentation/widgets/failure_banner.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider).asData?.value;
    return Scaffold(
      appBar: AppBar(title: const Text('کافه‌دیت')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    size: 72,
                    color: Color(0xff174a40),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'ورود شما با موفقیت انجام شد',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    auth?.user?.userName ?? '',
                    textDirection: TextDirection.ltr,
                  ),
                  const SizedBox(height: 24),
                  FailureBanner(failure: auth?.failure),
                  OutlinedButton(
                    onPressed: auth?.busy == true
                        ? null
                        : () {
                            ref.read(authControllerProvider.notifier).logout();
                          },
                    child: const Text('خروج از حساب'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
