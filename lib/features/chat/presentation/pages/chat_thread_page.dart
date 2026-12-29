import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/error_mapping/map_exception.dart';
import '../../../services/service_support.dart';
import '../../data/models/chat_models.dart';
import '../../providers/chat_providers.dart';
import '../widgets/voice_composer.dart';

class ChatThreadPage extends ConsumerStatefulWidget {
  const ChatThreadPage({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatThreadPage> createState() => _ChatThreadPageState();
}

enum _ThreadAction { mute, clear, block }

enum _MessageAction { reply, edit, hide, delete }

class _ChatThreadPageState extends ConsumerState<ChatThreadPage>
    with WidgetsBindingObserver {
  final _text = TextEditingController();
  final _player = AudioPlayer();
  final _messages = <int, ChatMessage>{};
  ChatThread? _thread;
  ChatMessage? _reply;
  Object? _error;
  bool _loading = false;
  bool _refreshAgain = false;
  bool _hasMore = false;
  bool _busy = false;
  bool _resumed = true;
  bool _online = false;
  bool _checkingPresence = false;
  bool _startingPlayback = false;
  int? _playing;
  int _readSent = 0;
  String? _peerActivity;
  Timer? _activityTimeout;
  Timer? _presenceTimer;
  DateTime? _lastTyping;
  StreamSubscription<void>? _audioComplete;
  ({String id, String text, int? reply})? _textAttempt;
  ({String id, Uint8List bytes, int? reply})? _voiceAttempt;

  String get _id => widget.conversationId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audioComplete = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = null);
    });
    unawaited(_load());
    _presenceTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => unawaited(_presence()),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _presenceTimer?.cancel();
    _activityTimeout?.cancel();
    unawaited(_audioComplete?.cancel());
    unawaited(_player.dispose());
    _text.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (_resumed) unawaited(_load());
  }

  Future<void> _load({bool older = false}) async {
    if (_loading) {
      if (!older) _refreshAgain = true;
      return;
    }
    final before = older && _messages.isNotEmpty
        ? _messages.keys.reduce(math.min)
        : null;
    final visibleCount = math.max(40, _messages.length);
    final repository = ref.read(chatRepositoryProvider);
    setState(() => _loading = true);
    try {
      final result = await repository.history(
        _id,
        before: before,
        take: older ? 40 : math.min(100, visibleCount),
      );
      if (!mounted) return;
      final window = [...result.messages];
      var hasMore = result.hasMore;
      while (!older && hasMore && window.length < visibleCount) {
        final batch = await repository.history(
          _id,
          before: window.first.sequence,
          take: math.min(100, visibleCount - window.length),
        );
        if (!mounted) return;
        window.insertAll(0, batch.messages);
        hasMore = batch.hasMore;
      }
      setState(() {
        _thread = result.thread;
        if (!older) _messages.clear();
        _messages.addEntries(window.map((m) => MapEntry(m.sequence, m)));
        _hasMore = hasMore;
        _error = null;
      });
      if (!older) {
        final incoming = window
            .where((m) => !m.mine && !m.isSystem)
            .fold(0, (sequence, m) => math.max(sequence, m.sequence));
        if (_resumed &&
            ModalRoute.of(context)?.isCurrent != false &&
            !result.thread.restricted &&
            incoming > math.max(_readSent, result.thread.readThrough)) {
          _readSent = incoming;
          try {
            await repository.acknowledge(_id, incoming, read: true);
          } catch (_) {
            _readSent = 0;
          }
        }
        if (mounted && !_checkingPresence && _thread?.peerId != null) {
          if (_lastPresence == null) unawaited(_presence());
        }
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        if (_refreshAgain) {
          _refreshAgain = false;
          unawaited(_load());
        }
      }
    }
  }

  DateTime? _lastPresence;

  Future<void> _presence() async {
    final peer = _thread?.peerId;
    if (_checkingPresence || !_resumed || peer == null) return;
    _checkingPresence = true;
    _lastPresence = DateTime.now();
    try {
      final online = await ref.read(chatRepositoryProvider).isOnline(peer);
      if (mounted) setState(() => _online = online);
    } catch (_) {
      if (mounted) setState(() => _online = false);
    } finally {
      _checkingPresence = false;
    }
  }

  Future<void> _run(Future<void> Function() task) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await task();
      if (mounted) await _load();
    } catch (error) {
      if (mounted) showServiceMessage(context, mapException(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _typing(String text) {
    if (text.isEmpty || _thread?.canSend != true) return;
    final now = DateTime.now();
    if (_lastTyping != null &&
        now.difference(_lastTyping!) < const Duration(seconds: 3)) {
      return;
    }
    _lastTyping = now;
    unawaited(ref.read(chatConnectionProvider).activity(_id, 'typing', true));
  }

  Future<void> _sendText() async {
    final text = _text.text.trim();
    if (text.isEmpty || _thread?.canSend != true) return;
    final reply = _reply?.sequence;
    final previous = _textAttempt;
    final requestId = previous?.text == text && previous?.reply == reply
        ? previous!.id
        : createRequestId();
    _textAttempt = (id: requestId, text: text, reply: reply);
    await _run(() async {
      await ref
          .read(chatRepositoryProvider)
          .sendText(_id, requestId, text, replyTo: reply);
      if (!mounted) return;
      _textAttempt = null;
      _text.clear();
      setState(() => _reply = null);
      unawaited(
        ref.read(chatConnectionProvider).activity(_id, 'typing', false),
      );
    });
  }

  Future<bool> _sendVoice(Uint8List bytes) async {
    if (_busy || _thread?.canSend != true) return false;
    var sent = false;
    final reply = _reply?.sequence;
    final previous = _voiceAttempt;
    final requestId =
        identical(bytes, previous?.bytes) && previous?.reply == reply
        ? previous!.id
        : createRequestId();
    _voiceAttempt = (id: requestId, bytes: bytes, reply: reply);
    await _run(() async {
      await ref
          .read(chatRepositoryProvider)
          .sendVoice(_id, requestId, bytes, replyTo: reply);
      sent = true;
      if (!mounted) return;
      _voiceAttempt = null;
      setState(() => _reply = null);
    });
    return sent;
  }

  Future<void> _play(ChatMessage message) async {
    if (_startingPlayback) return;
    _startingPlayback = true;
    try {
      await _player.stop();
      if (!mounted) return;
      final wasPlaying = _playing == message.sequence;
      setState(() => _playing = null);
      if (wasPlaying) return;
      final bytes = await ref
          .read(chatRepositoryProvider)
          .voice(_id, message.sequence);
      if (!mounted) return;
      setState(() => _playing = message.sequence);
      await _player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } catch (error) {
      if (mounted) {
        setState(() => _playing = null);
        showServiceMessage(context, mapException(error).message);
      }
    } finally {
      _startingPlayback = false;
    }
  }

  Future<bool> _confirm(String title, String label) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(label),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _threadAction(_ThreadAction action, ChatThread thread) async {
    final repository = ref.read(chatRepositoryProvider);
    switch (action) {
      case _ThreadAction.mute:
        await _run(() => repository.mute(_id, !thread.muted));
      case _ThreadAction.clear:
        if (await _confirm('تاریخچهٔ گفتگو برای شما پاک شود؟', 'پاک کردن') &&
            mounted) {
          await _run(() => repository.clear(_id, thread.lastSequence));
        }
      case _ThreadAction.block:
        final peer = thread.peerId;
        if (peer != null &&
            await _confirm('این کاربر مسدود شود؟', 'مسدود کردن') &&
            mounted) {
          try {
            await repository.block(peer, true);
            if (mounted) context.pop();
          } catch (error) {
            if (mounted)
              showServiceMessage(context, mapException(error).message);
          }
        }
    }
  }

  Future<void> _messageAction(
    _MessageAction action,
    ChatMessage message,
  ) async {
    switch (action) {
      case _MessageAction.reply:
        setState(() => _reply = message);
      case _MessageAction.edit:
        final value = await showDialog<String>(
          context: context,
          builder: (_) => _EditMessageDialog(text: message.text ?? ''),
        );
        if (value != null && mounted) {
          await _run(
            () => ref
                .read(chatRepositoryProvider)
                .edit(_id, message.sequence, value),
          );
        }
      case _MessageAction.hide || _MessageAction.delete:
        final everyone = action == _MessageAction.delete;
        if (await _confirm(
              everyone
                  ? 'پیام برای هر دو نفر حذف شود؟'
                  : 'پیام برای شما حذف شود؟',
              'حذف پیام',
            ) &&
            mounted) {
          await _run(
            () => ref
                .read(chatRepositoryProvider)
                .remove(_id, message.sequence, everyone: everyone),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(chatEventsProvider, (_, next) {
      final event = next.asData?.value;
      if (event == null ||
          (event.conversationId != null && event.conversationId != _id))
        return;
      if (event.activity == null) {
        unawaited(_load());
      } else {
        _activityTimeout?.cancel();
        setState(() => _peerActivity = event.active ? event.activity : null);
        if (event.active) {
          _activityTimeout = Timer(const Duration(seconds: 5), () {
            if (mounted) setState(() => _peerActivity = null);
          });
        }
      }
    });
    final thread = _thread;
    final messages = _messages.values.toList()
      ..sort((first, second) => second.sequence.compareTo(first.sequence));
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(thread?.title ?? 'گفتگو'),
            if (_peerActivity != null)
              Text(
                _peerActivity == 'recording'
                    ? 'در حال ضبط صدا…'
                    : 'در حال نوشتن…',
                style: Theme.of(context).textTheme.labelSmall,
              )
            else if (_online && thread?.restricted == false)
              Text('آنلاین', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
        actions: [
          if (thread != null && !thread.restricted)
            PopupMenuButton<_ThreadAction>(
              enabled: !_busy,
              onSelected: (action) => _threadAction(action, thread),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _ThreadAction.mute,
                  child: Text(thread.muted ? 'لغو بی‌صدا' : 'بی‌صدا کردن'),
                ),
                if (thread.lastSequence > 0 && thread.state != 'Pending')
                  const PopupMenuItem(
                    value: _ThreadAction.clear,
                    child: Text('پاک کردن تاریخچه'),
                  ),
                if (thread.peerId != null)
                  const PopupMenuItem(
                    value: _ThreadAction.block,
                    child: Text('مسدود کردن کاربر'),
                  ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_loading) const LinearProgressIndicator(),
            if (_error case final error?)
              ServiceFailure(error: error, retry: _load),
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(14),
                itemCount: messages.length + (_hasMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == messages.length) {
                    return TextButton(
                      onPressed: _loading ? null : () => _load(older: true),
                      child: const Text('پیام‌های قبلی'),
                    );
                  }
                  final message = messages[index];
                  return _MessageBubble(
                    key: ValueKey(message.sequence),
                    message: message,
                    thread: thread!,
                    busy: _busy,
                    playing: _playing == message.sequence,
                    onPlay: () => _play(message),
                    onAction: (action) => _messageAction(action, message),
                  );
                },
              ),
            ),
            if (thread?.restricted == true)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('این گفتگو در دسترس نیست.'),
              )
            else if (thread?.incomingRequest == true &&
                thread?.state == 'Pending')
              OverflowBar(
                alignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => ref
                                .read(chatRepositoryProvider)
                                .decide(_id, thread!.lastSequence, false),
                          ),
                    child: const Text('رد درخواست'),
                  ),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => ref
                                .read(chatRepositoryProvider)
                                .decide(_id, thread!.lastSequence, true),
                          ),
                    child: const Text('پذیرش گفتگو'),
                  ),
                ],
              )
            else if (thread?.state == 'Pending' || thread?.state == 'Rejected')
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  thread!.state == 'Pending'
                      ? 'در انتظار پذیرش درخواست گفتگو'
                      : 'درخواست گفتگو پذیرفته نشد',
                ),
              ),
            if (thread?.canSend == true) ...[
              if (_reply case final reply?)
                ListTile(
                  dense: true,
                  title: Text(
                    reply.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  leading: const Icon(Icons.reply),
                  trailing: IconButton(
                    tooltip: 'لغو پاسخ',
                    onPressed: _busy
                        ? null
                        : () => setState(() => _reply = null),
                    icon: const Icon(Icons.close),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Row(
                  children: [
                    VoiceComposer(
                      enabled: !_busy,
                      onSend: _sendVoice,
                      onRecording: (active) => ref
                          .read(chatConnectionProvider)
                          .activity(_id, 'recording', active),
                    ),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('chat-compose'),
                        controller: _text,
                        enabled: !_busy,
                        maxLength: 4000,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        decoration: const InputDecoration(
                          labelText: 'پیام',
                          counterText: '',
                        ),
                        onChanged: _typing,
                        onSubmitted: (_) => _sendText(),
                      ),
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _text,
                      builder: (_, value, _) => IconButton(
                        key: const ValueKey('chat-send'),
                        tooltip: 'ارسال پیام',
                        onPressed: _busy || value.text.trim().isEmpty
                            ? null
                            : _sendText,
                        icon: const Icon(Icons.send),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    required this.message,
    required this.thread,
    required this.busy,
    required this.playing,
    required this.onPlay,
    required this.onAction,
  });

  final ChatMessage message;
  final ChatThread thread;
  final bool busy;
  final bool playing;
  final VoidCallback onPlay;
  final ValueChanged<_MessageAction> onAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final readable = !message.deleted && !message.isSystem;
    return Align(
      alignment: message.isSystem
          ? Alignment.center
          : message.mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Card(
        color: message.mine
            ? colors.primaryContainer
            : colors.surfaceContainerHigh,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 5, 6, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (message.replyPreview case final quote?)
                        Text(
                          quote,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      if (message.isVoice && !message.deleted)
                        TextButton.icon(
                          onPressed: onPlay,
                          icon: Icon(playing ? Icons.stop : Icons.play_arrow),
                          label: Text(
                            playing ? 'توقف پیام صوتی' : 'پخش پیام صوتی',
                          ),
                        )
                      else
                        Text(message.label),
                      if (message.mine && readable)
                        Text(
                          [
                            if (message.edited) 'ویرایش‌شده',
                            if (thread.peerReadThrough >= message.sequence)
                              'خوانده شد'
                            else if (thread.peerDeliveredThrough >=
                                message.sequence)
                              'تحویل شد'
                            else
                              'ارسال شد',
                          ].join(' · '),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                    ],
                  ),
                ),
                if (readable && !thread.restricted)
                  PopupMenuButton<_MessageAction>(
                    tooltip: 'گزینه‌های پیام',
                    enabled: !busy,
                    onSelected: onAction,
                    itemBuilder: (_) => [
                      if (thread.canSend)
                        const PopupMenuItem(
                          value: _MessageAction.reply,
                          child: Text('پاسخ'),
                        ),
                      if (message.mine && !message.isVoice && thread.canSend)
                        const PopupMenuItem(
                          value: _MessageAction.edit,
                          child: Text('ویرایش'),
                        ),
                      const PopupMenuItem(
                        value: _MessageAction.hide,
                        child: Text('حذف برای من'),
                      ),
                      if (message.mine)
                        const PopupMenuItem(
                          value: _MessageAction.delete,
                          child: Text('حذف برای هر دو'),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditMessageDialog extends StatefulWidget {
  const _EditMessageDialog({required this.text});
  final String text;

  @override
  State<_EditMessageDialog> createState() => _EditMessageDialogState();
}

class _EditMessageDialogState extends State<_EditMessageDialog> {
  late final _text = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('ویرایش پیام'),
    content: TextField(
      controller: _text,
      autofocus: true,
      maxLength: 4000,
      maxLines: 4,
      onChanged: (_) => setState(() {}),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('انصراف'),
      ),
      FilledButton(
        onPressed: _text.text.trim().isEmpty
            ? null
            : () => Navigator.pop(context, _text.text.trim()),
        child: const Text('ذخیره'),
      ),
    ],
  );
}
