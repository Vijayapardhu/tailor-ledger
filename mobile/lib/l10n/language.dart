enum TeluguFont {
  hind('HindGuntur', 'హింద్ గుంటూరు', 'hindguntur/OFL.txt', 'Hind Guntur'),
  mandali('Mandali', 'మండలి', 'mandali/OFL.txt', 'Mandali'),
  noto('NotoSansTelugu', 'నోటో సాన్స్', 'OFL.txt', 'Noto Sans Telugu');

  final String family, label, license, displayName;
  const TeluguFont(this.family, this.label, this.license, this.displayName);
  static TeluguFont parse(Object? v) =>
      values.firstWhere((f) => f.family == v, orElse: () => hind);
  List<String> get fallback => [family, if (this != noto) noto.family];
}

enum Language {
  telugu('te-IN', 'తెలుగు'),
  english('en-IN', 'English'),
  hindi('hi-IN', 'हिन्दी');

  const Language(this.code, this.label);
  final String code, label;
  static Language parse(String? code) =>
      values.firstWhere((l) => l.code == code, orElse: () => english);
}

// The active app profile changes only at the setup/settings boundary.
// A profile switch rebuilds the navigation root. Saved values are not translated.
Language language = Language.telugu;
String tr(String te, String en, String hi) => switch (language) {
  Language.telugu => te,
  Language.english => en,
  Language.hindi => hi,
};
