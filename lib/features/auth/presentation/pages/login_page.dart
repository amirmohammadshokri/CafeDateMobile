import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/presentation/widgets/auth_frame.dart';
import '../../../../shared/presentation/widgets/failure_banner.dart';
import '../controllers/auth_controller.dart';
import '../../domain/entities/registration_path.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() {
    return _LoginPageState();
  }
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final phone = TextEditingController();
  RegistrationPath registrationPath = RegistrationPath.personal;
  @override
  void dispose() {
    phone.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final success = await ref
        .read(authControllerProvider.notifier)
        .requestOtp(phone.text, registrationPath: registrationPath);
    if (success && mounted) {
      context.go('/otp');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider).asData?.value;
    final busy = auth?.busy ?? false;
    return AuthFrame(
      title: registrationPath == RegistrationPath.venueOwner
          ? 'معرفی کسب‌وکار شما'
          : 'شروع یک آشنایی تازه',
      subtitle: registrationPath == RegistrationPath.venueOwner
          ? 'ثبت مسئول مکان، معرفی محل قرار و مدیریت آفرها و تبلیغات'
          : 'شماره موبایل خود را برای دریافت کد ورود وارد کنید.',
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FailureBanner(failure: auth?.failure),
            SegmentedButton<RegistrationPath>(
              segments: const [
                ButtonSegment(
                  value: RegistrationPath.personal,
                  label: Text('کاربر'),
                ),
                ButtonSegment(
                  value: RegistrationPath.venueOwner,
                  label: Text('صاحب محل قرار'),
                ),
              ],
              selected: {registrationPath},
              onSelectionChanged: busy
                  ? null
                  : (values) =>
                        setState(() => registrationPath = values.single),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: phone,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              maxLength: 30,
              enabled: !busy,
              decoration: const InputDecoration(
                labelText: 'شماره موبایل',
                hintText: '09123456789',
                counterText: '',
              ),
              onSubmitted: (_) {
                if (!busy) {
                  submit();
                }
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: busy ? null : submit,
              child: busy
                  ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('دریافت کد ورود'),
            ),
            const SizedBox(height: 20),
            const Text(
              'کد تأیید برای ورود به حساب شما استفاده می‌شود.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.blueGrey),
            ),
          ],
        ),
      ),
    );
  }
}
