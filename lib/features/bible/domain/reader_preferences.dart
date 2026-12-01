import 'dart:convert';

class ReaderPreferences {
  const ReaderPreferences({
    this.fontSize = 20,
    this.lineHeight = 1.55,
    this.horizontalMargin = 16,
    this.nightMode = false,
    this.comparisonTranslationId,
  });

  static const defaults = ReaderPreferences();

  final double fontSize;
  final double lineHeight;
  final double horizontalMargin;
  final bool nightMode;
  final String? comparisonTranslationId;

  ReaderPreferences copyWith({
    double? fontSize,
    double? lineHeight,
    double? horizontalMargin,
    bool? nightMode,
    String? comparisonTranslationId,
    bool clearComparisonTranslation = false,
  }) {
    return ReaderPreferences(
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      horizontalMargin: horizontalMargin ?? this.horizontalMargin,
      nightMode: nightMode ?? this.nightMode,
      comparisonTranslationId: clearComparisonTranslation
          ? null
          : comparisonTranslationId ?? this.comparisonTranslationId,
    );
  }

  String toJson() => jsonEncode({
        'fontSize': fontSize,
        'lineHeight': lineHeight,
        'horizontalMargin': horizontalMargin,
        'nightMode': nightMode,
        if (comparisonTranslationId != null)
          'comparisonTranslationId': comparisonTranslationId,
      });

  factory ReaderPreferences.fromJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Reader preferences must be a JSON object.');
    }

    double readNumber(String key, double fallback, double min, double max) {
      final value = decoded[key];
      if (value == null) return fallback;
      if (value is! num || !value.toDouble().isFinite) {
        throw FormatException('Reader preference "$key" must be a number.');
      }
      final number = value.toDouble();
      if (number < min || number > max) {
        throw FormatException('Reader preference "$key" is out of range.');
      }
      return number;
    }

    final nightMode = decoded['nightMode'];
    if (nightMode != null && nightMode is! bool) {
      throw const FormatException(
          'Reader preference "nightMode" must be bool.');
    }
    final comparison = decoded['comparisonTranslationId'];
    if (comparison != null && comparison is! String) {
      throw const FormatException(
        'Reader preference "comparisonTranslationId" must be a string.',
      );
    }

    return ReaderPreferences(
      fontSize: readNumber('fontSize', 20, 14, 36),
      lineHeight: readNumber('lineHeight', 1.55, 1.2, 2.2),
      horizontalMargin: readNumber('horizontalMargin', 16, 8, 40),
      nightMode: nightMode as bool? ?? false,
      comparisonTranslationId: comparison as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ReaderPreferences &&
      other.fontSize == fontSize &&
      other.lineHeight == lineHeight &&
      other.horizontalMargin == horizontalMargin &&
      other.nightMode == nightMode &&
      other.comparisonTranslationId == comparisonTranslationId;

  @override
  int get hashCode => Object.hash(
        fontSize,
        lineHeight,
        horizontalMargin,
        nightMode,
        comparisonTranslationId,
      );
}
