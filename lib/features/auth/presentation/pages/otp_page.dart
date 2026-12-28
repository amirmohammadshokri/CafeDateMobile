import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/configuration/app_configuration.dart';
import '../../../../shared/presentation/widgets/auth_frame.dart';
import '../../../../shared/presentation/widgets/failure_banner.dart';
import '../controllers/auth_controller.dart';

class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({super.key});
  @override
  ConsumerState<OtpPage> createState() {
    return _OtpPageState();
  }
}

class _OtpPageState extends ConsumerState<OtpPage> {
  final code = TextEditingController();
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider).asData?.value;
    final challenge = auth?.challenge;
    if (challenge == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final retry =
        (challenge.retryAt.difference(DateTime.now()).inMilliseconds / 1000)
            .ceil();
    final expired = DateTime.now().isAfter(challenge.expiresAt);
    return AuthFrame(
      title: 'کد ورود را وارد کنید',
      subtitle: 'شماره موبایل: \u2066${auth!.phone}\u2069',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FailureBanner(failure: auth.failure),
          if (AppConfiguration.canShowTestOtp && challenge.testCode != null)
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(
                  color: Color(0xff402b00),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                child: SelectableText(
                  'فقط محیط توسعه — کد تست: ${challenge.testCode}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          TextField(
            controller: code,
            enabled: !auth.busy,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            maxLength: 6,
            decoration: InputDecoration(
              labelText: 'کد شش‌رقمی',
              errorText: expired
                  ? 'اعتبار کد تمام شده است. کد جدید بگیرید.'
                  : null,
            ),
            onSubmitted: (_) {
              if (!auth.busy && !expired) {
                ref.read(authControllerProvider.notifier).verifyOtp(code.text);
              }
            },
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: auth.busy || expired
                ? null
                : () {
                    ref
                        .read(authControllerProvider.notifier)
                        .verifyOtp(code.text);
                  },
            child: auth.busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('تأیید و ورود'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: retry > 0 || auth.busy
                ? null
                : () async {
                    if (await ref
                        .read(authControllerProvider.notifier)
                        .requestOtp(auth.phone)) {
                      code.clear();
                    }
                  },
            child: Text(
              retry > 0 ? 'ارسال مجدد تا $retry ثانیه دیگر' : 'دریافت کد جدید',
            ),
          ),
          TextButton(
            onPressed: auth.busy
                ? null
                : () {
                    ref.read(authControllerProvider.notifier).resetChallenge();
                  },
            child: const Text('تغییر شماره موبایل'),
          ),
        ],
      ),
    );
  }
}
