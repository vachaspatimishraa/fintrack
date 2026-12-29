class LanguageEntity {
  final String code; // en, hi
  final String name;
  final String nativeName;
  final String locale;
  final bool isRTL;

  const LanguageEntity({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.locale,
    this.isRTL = false,
  });

  LanguageEntity copyWith({
    String? code,
    String? name,
    String? nativeName,
    String? locale,
    bool? isRTL,
  }) {
    return LanguageEntity(
      code: code ?? this.code,
      name: name ?? this.name,
      nativeName: nativeName ?? this.nativeName,
      locale: locale ?? this.locale,
      isRTL: isRTL ?? this.isRTL,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LanguageEntity &&
        other.code == code &&
        other.name == name &&
        other.nativeName == nativeName &&
        other.locale == locale &&
        other.isRTL == isRTL;
  }

  @override
  int get hashCode => Object.hash(code, name, nativeName, locale, isRTL);

  static const List<LanguageEntity> supportedLanguages = [
    LanguageEntity(code: 'en', name: 'English', nativeName: 'English', locale: 'en_US'),
    LanguageEntity(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी', locale: 'hi_IN'),
  ];
}
