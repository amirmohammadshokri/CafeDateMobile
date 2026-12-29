import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/error_mapping/map_exception.dart';
import '../../../services/service_support.dart';
import '../../providers/chat_providers.dart';

class StartChatButton extends ConsumerStatefulWidget {
  const StartChatButton({
    super.key,
    required this.peerId,
    this.matched = false,
  });

  final String peerId;
  final bool matched;

  @override
  ConsumerState<StartChatButton> createState() => _StartChatButtonState();
}

class _StartChatButtonState extends ConsumerState<StartChatButton> {
  bool _busy = false;
  String? _lastIntroduction;
  String? _requestId;

  Future<void> _open() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final introduction = widget.matched
          ? null
          : await showDialog<String>(
              context: context,
              builder: (_) => const _IntroductionDialog(),
            );
      if (!mounted || (!widget.matched && introduction == null)) return;
      if (_lastIntroduction != introduction) _requestId = null;
      _lastIntroduction = introduction;
      final id = await ref
          .read(chatRepositoryProvider)
          .open(
            widget.peerId,
            _requestId ??= createRequestId(),
            introduction: introduction,
          );
      _requestId = null;
      if (mounted) await context.push('/chat/thread/$id');
    } catch (error) {
      if (mounted) showServiceMessage(context, mapException(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: _busy ? null : _open,
    icon: const Icon(Icons.chat_bubble_outline),
    label: Text(widget.matched ? 'شروع گفتگو' : 'درخواست گفتگو'),
  );
}

class _IntroductionDialog extends StatefulWidget {
  const _IntroductionDialog();

  @override
  State<_IntroductionDialog> createState() => _IntroductionDialogState();
}

class _IntroductionDialogState extends State<_IntroductionDialog> {
  String _text = '';

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('درخواست گفتگو'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'اگر هنوز مچ نشده باشید، ارسال درخواست یک اعتبار گفتگو مصرف می‌کند.',
        ),
        TextField(
          autofocus: true,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'پیام معرفی'),
          onChanged: (value) => setState(() => _text = value.trim()),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('انصراف'),
      ),
      FilledButton(
        onPressed: _text.isEmpty ? null : () => Navigator.pop(context, _text),
        child: const Text('ارسال درخواست'),
      ),
    ],
  );
}
