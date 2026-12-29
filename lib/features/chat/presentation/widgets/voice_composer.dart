import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';

import '../../data/models/chat_voice.dart';

class VoiceComposer extends StatelessWidget {
  const VoiceComposer({
    super.key,
    required this.enabled,
    required this.onSend,
    required this.onRecording,
  });

  final bool enabled;
  final Future<bool> Function(Uint8List bytes) onSend;
  final ValueChanged<bool> onRecording;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'پیام صوتی',
    onPressed: enabled
        ? () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            isDismissible: false,
            enableDrag: false,
            builder: (_) =>
                _VoiceSheet(onSend: onSend, onRecording: onRecording),
          )
        : null,
    icon: const Icon(Icons.mic_none),
  );
}

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet({required this.onSend, required this.onRecording});

  final Future<bool> Function(Uint8List bytes) onSend;
  final ValueChanged<bool> onRecording;

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> {
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  StreamSubscription<Uint8List>? _chunks;
  Timer? _timer;
  BytesBuilder? _pcm;
  Uint8List? _wav;
  String? _error;
  bool _recording = false;
  bool _busy = false;

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_chunks?.cancel());
    unawaited(_recorder.dispose());
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _record() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted)
          setState(() => _error = 'دسترسی به میکروفون داده نشده است.');
        return;
      }
      if (!mounted) return;
      await _player.stop();
      final samples = BytesBuilder(copy: false);
      _pcm = samples;
      final source = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: voiceSampleRate,
          numChannels: 1,
        ),
      );
      if (!mounted) return;
      _chunks = source.listen(
        (bytes) {
          final limit = voiceSampleRate * 2 * voiceDurationLimit.inSeconds;
          final remaining = limit - samples.length;
          if (remaining > 0) {
            samples.add(
              bytes.length <= remaining
                  ? bytes
                  : Uint8List.sublistView(bytes, 0, remaining),
            );
          }
          if (samples.length >= limit && !_busy) unawaited(_stop());
        },
        onError: (Object _) {
          if (mounted) setState(() => _error = 'ضبط صدا قطع شد.');
          if (mounted && !_busy) unawaited(_stop());
        },
      );
      setState(() {
        _wav = null;
        _recording = true;
      });
      widget.onRecording(true);
      _timer = Timer(const Duration(seconds: 118), () => unawaited(_stop()));
    } catch (_) {
      if (mounted) setState(() => _error = 'میکروفون در دسترس نیست.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    if (!_recording || _busy) return;
    setState(() => _busy = true);
    _timer?.cancel();
    try {
      await _recorder.stop();
      await _chunks?.cancel();
      final bytes = encodeChatVoice(_pcm!.takeBytes());
      if (mounted) setState(() => _wav = bytes);
    } catch (_) {
      if (mounted) setState(() => _error = 'صدایی ثبت نشد. دوباره ضبط کنید.');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _recording = false;
        });
        widget.onRecording(false);
      }
    }
  }

  Future<void> _choose() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['wav'],
        withReadStream: true,
      );
      final file = result?.files.single;
      if (file == null || !mounted) return;
      if (file.size > voiceLimitBytes) {
        setState(() => _error = 'حجم فایل صوتی باید حداکثر ۵ مگابایت باشد.');
        return;
      }
      final stream = file.readStream;
      final bytes = stream == null
          ? file.bytes
          : (await stream.fold(
              BytesBuilder(copy: false),
              (buffer, chunk) => buffer..add(chunk),
            )).takeBytes();
      if (!mounted) return;
      if (bytes == null || !isChatVoice(bytes)) {
        setState(
          () => _error =
              'فایل WAV تک‌کاناله و PCM شانزده‌بیتی تا دو دقیقه انتخاب کنید.',
        );
        return;
      }
      setState(() => _wav = bytes);
    } catch (_) {
      if (mounted) setState(() => _error = 'خواندن فایل صوتی ممکن نشد.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    final wav = _wav;
    if (wav == null) return;
    setState(() => _busy = true);
    try {
      if (await widget.onSend(wav) && mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _preview() async {
    try {
      await _player.play(BytesSource(_wav!, mimeType: 'audio/wav'));
    } catch (_) {
      if (mounted) setState(() => _error = 'پخش پیش‌نمایش ممکن نشد.');
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_recording && !_busy,
    child: SafeArea(
      minimum: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('پیام صوتی', style: Theme.of(context).textTheme.titleLarge),
          if (_recording) const Text('در حال ضبط صدا…'),
          if (_error case final error?) Text(error),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : (_recording ? _stop : _record),
                icon: Icon(_recording ? Icons.stop : Icons.mic),
                label: Text(_recording ? 'پایان ضبط' : 'ضبط صدا'),
              ),
              if (!_recording)
                OutlinedButton(
                  onPressed: _busy ? null : _choose,
                  child: const Text('انتخاب WAV'),
                ),
              if (_wav != null)
                TextButton(
                  onPressed: _busy ? null : _preview,
                  child: const Text('پیش‌نمایش'),
                ),
              FilledButton(
                onPressed: _wav == null || _busy ? null : _send,
                child: const Text('ارسال صدا'),
              ),
              TextButton(
                onPressed: _busy || _recording
                    ? null
                    : () => Navigator.pop(context),
                child: const Text('بستن'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
