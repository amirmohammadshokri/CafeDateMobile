class MobileNumber {
  static String normalize(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      buffer.writeCharCode(
        rune >= 0x06f0 && rune <= 0x06f9
            ? rune - 0x06f0 + 48
            : rune >= 0x0660 && rune <= 0x0669
            ? rune - 0x0660 + 48
            : rune,
      );
    }
    var value = buffer.toString().replaceAll(RegExp(r'[\s-]'), '');
    if (value.startsWith('0098')) {
      value = value.substring(4);
    } else if (value.startsWith('+98')) {
      value = value.substring(3);
    } else if (value.startsWith('98')) {
      value = value.substring(2);
    } else if (value.startsWith('0')) {
      value = value.substring(1);
    }
    if (!RegExp(r'^9[0-9]{9}$').hasMatch(value)) {
      throw const FormatException('شماره موبایل معتبر وارد کنید.');
    }
    return '+98$value';
  }
}
