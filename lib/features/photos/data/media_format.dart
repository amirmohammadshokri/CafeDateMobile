enum MediaFormat {
  jpeg('image/jpeg', 'jpg'),
  png('image/png', 'png'),
  webp('image/webp', 'webp'),
  pdf('application/pdf', 'pdf');

  const MediaFormat(this.mimeType, this.extension);

  final String mimeType;
  final String extension;

  static MediaFormat? identify(List<int> header) {
    bool matches(List<int> signature, [int offset = 0]) =>
        header.length >= offset + signature.length &&
        Iterable<int>.generate(
          signature.length,
        ).every((index) => header[offset + index] == signature[index]);

    if (matches(const [255, 216, 255])) return jpeg;
    if (matches(const [137, 80, 78, 71, 13, 10, 26, 10])) return png;
    if (matches('RIFF'.codeUnits) && matches('WEBP'.codeUnits, 8)) return webp;
    if (matches('%PDF-'.codeUnits)) return pdf;
    return null;
  }
}
