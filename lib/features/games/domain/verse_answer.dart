/// The typed recall compares words, not keys: accents, capitals and
/// punctuation do not count as mistakes.
String normalizeVerse(String text) {
  const Map<String, String> accents = <String, String>{
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ä': 'a',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'ö': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  final StringBuffer out = StringBuffer();
  for (final String char in text.toLowerCase().split('')) {
    final String? plain = accents[char];
    final String value = plain ?? char;
    if (RegExp(r'[a-z0-9]').hasMatch(value)) {
      out.write(value);
    } else {
      out.write(' ');
    }
  }
  return out.toString().split(RegExp(r'\s+')).where((String w) => w.isNotEmpty).join(' ');
}

/// True when the typed words are the words of the verse.
bool verseMatches(String typed, String target) =>
    normalizeVerse(typed) == normalizeVerse(target);
