import 'dart:typed_data';

const voiceSampleRate = 16000;
const voiceLimitBytes = 5 * 1024 * 1024;
const voiceDurationLimit = Duration(seconds: 120);

Uint8List encodeChatVoice(Uint8List pcm) {
  if (pcm.isEmpty ||
      pcm.length.isOdd ||
      pcm.length > voiceSampleRate * 2 * voiceDurationLimit.inSeconds) {
    throw const FormatException('صدای ضبط‌شده معتبر نیست.');
  }
  final bytes = Uint8List(44 + pcm.length);
  final header = ByteData.sublistView(bytes, 0, 44);
  bytes.setRange(0, 4, 'RIFF'.codeUnits);
  header.setUint32(4, bytes.length - 8, Endian.little);
  bytes.setRange(8, 16, 'WAVEfmt '.codeUnits);
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, voiceSampleRate, Endian.little);
  header.setUint32(28, voiceSampleRate * 2, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  bytes.setRange(36, 40, 'data'.codeUnits);
  header.setUint32(40, pcm.length, Endian.little);
  bytes.setRange(44, bytes.length, pcm);
  return bytes;
}

bool isChatVoice(Uint8List bytes) {
  if (bytes.length <= 44 ||
      bytes.length > voiceLimitBytes ||
      bytes.length.isOdd) {
    return false;
  }
  final header = ByteData.sublistView(bytes, 0, 44);
  final rate = header.getUint32(24, Endian.little);
  return String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
      String.fromCharCodes(bytes.skip(8).take(8)) == 'WAVEfmt ' &&
      String.fromCharCodes(bytes.skip(36).take(4)) == 'data' &&
      header.getUint32(4, Endian.little) == bytes.length - 8 &&
      header.getUint32(16, Endian.little) == 16 &&
      header.getUint16(20, Endian.little) == 1 &&
      header.getUint16(22, Endian.little) == 1 &&
      const {8000, 16000, 22050, 24000, 44100, 48000}.contains(rate) &&
      header.getUint32(28, Endian.little) == rate * 2 &&
      header.getUint16(32, Endian.little) == 2 &&
      header.getUint16(34, Endian.little) == 16 &&
      header.getUint32(40, Endian.little) == bytes.length - 44 &&
      bytes.length - 44 <= rate * 2 * voiceDurationLimit.inSeconds;
}
