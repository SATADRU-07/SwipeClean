class ByteFormatter {
  const ByteFormatter._();

  static String format(int bytes, {int decimals = 1}) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = bytes.toDouble();
    var index = 0;
    while (value >= 1024 && index < suffixes.length - 1) {
      value /= 1024;
      index++;
    }
    final formatted =
        index == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(decimals);
    return '$formatted ${suffixes[index]}';
  }
}
