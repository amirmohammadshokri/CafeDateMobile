import 'dart:typed_data';

import 'package:cafe_date_mobile/features/chat/data/models/chat_voice.dart';
import 'package:cafe_date_mobile/features/photos/data/media_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recorded PCM is serialized as the WAV format accepted by chat', () {
    final samples = Uint8List.fromList([0, 0, 5, 0, 255, 255, 0, 0]);
    final wav = encodeChatVoice(samples);
    final header = ByteData.sublistView(wav);
    expect(isChatVoice(wav), isTrue);
    expect(header.getUint16(22, Endian.little), 1);
    expect(header.getUint32(24, Endian.little), voiceSampleRate);
    expect(header.getUint32(40, Endian.little), samples.length);
    expect(wav.sublist(44), samples);
  });

  test('empty, damaged, and non-mono chat audio are rejected', () {
    expect(() => encodeChatVoice(Uint8List(0)), throwsFormatException);
    expect(() => encodeChatVoice(Uint8List(3)), throwsFormatException);
    expect(isChatVoice(Uint8List(44)), isFalse);
    final wav = encodeChatVoice(Uint8List(8))..[22] = 2;
    expect(isChatVoice(wav), isFalse);
  });

  test('file type uses the same content signatures as the backend', () {
    expect(MediaFormat.identify([255, 216, 255]), MediaFormat.jpeg);
    expect(
      MediaFormat.identify([137, 80, 78, 71, 13, 10, 26, 10]),
      MediaFormat.png,
    );
    expect(MediaFormat.identify('RIFF1234WEBP'.codeUnits), MediaFormat.webp);
    expect(MediaFormat.identify('%PDF-1.7'.codeUnits), MediaFormat.pdf);
    expect(MediaFormat.identify('photo.jpg'.codeUnits), isNull);
    expect(MediaFormat.identify([137, 80]), isNull);
  });
}
