// A design guard for the repository.
//
// The design system only works if widgets name a role (AppSurfaces, the type
// scale, AppScale) instead of a value. This script reads the source and reports
// the places that still hardcode a colour, a font size, a radius or a font
// family, plus the widgets that read the colour controller directly instead of
// asking the theme.
//
// It is a ratchet, not a cleanup: the counts in tool/design_baseline.json are
// what the tree has today. A pull request may not add to them (`--update`
// records a lower count after a migration). That keeps an existing defect from
// being copied into the next screen while the sweep runs.
//
//   dart run tool/design_guard.dart            check against the baseline
//   dart run tool/design_guard.dart --update   record the current counts
//   dart run tool/design_guard.dart --list     print every current violation
import 'dart:convert';
import 'dart:io';

class Rule {
  const Rule(this.id, this.pattern, this.message);

  final String id;
  final RegExp pattern;
  final String message;
}

class Violation {
  const Violation(this.path, this.line, this.rule, this.snippet);

  final String path;
  final int line;
  final String rule;
  final String snippet;

  @override
  String toString() => '$path:$line  [$rule]  $snippet';
}

final List<Rule> rules = <Rule>[
  Rule(
    'raw-color',
    RegExp(r'\bColors\.[A-Za-z]+(?:\.[A-Za-z]+)?'),
    'A colour written as a literal. Name a role from AppSurfaces instead.',
  ),
  Rule(
    'raw-font-size',
    RegExp(r'fontSize:\s*\d'),
    'A font size written as a number. Take the role from the theme type scale.',
  ),
  Rule(
    'raw-radius',
    RegExp(r'Radius\.circular\(\s*\d'),
    'A radius written as a number. Use the AppScale corner ladder.',
  ),
  Rule(
    'raw-font-family',
    RegExp(r"""fontFamily:\s*'"""),
    'A typeface named inside a widget. The theme carries the family the user '
        'picked; a reader takes the body or display role.',
  ),
  Rule(
    'controller-role',
    RegExp(
        r'colorController\.(primaryColor|textColor|backgroundColor|iconColor|accentColor|drawerColor)'),
    'A colour read from the controller. Ask AppSurfaces.of(context) so the '
        'widget follows the theme the app actually built.',
  ),
];

/// Paths that may contain raw values: the system that defines them, the
/// generated catalogs, and the palette table itself.
bool isExempt(String path) {
  const List<String> exempt = <String>[
    'lib/core/design_system/',
    'lib/l10n/',
    'lib/app/theme/color_controller.dart',
    'lib/core/constants/',
    'test/',
    'tool/',
  ];
  return exempt.any(path.startsWith);
}

void main(List<String> args) {
  final bool update = args.contains('--update');
  final bool list = args.contains('--list');
  final File baselineFile = File('tool/design_baseline.json');

  final List<Violation> violations = _scan();
  if (update) {
    baselineFile.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(_counts(violations))}\n');
    stdout.writeln('design_guard: baseline updated '
        '(${violations.length} known violations recorded).');
    return;
  }

  final Map<String, Map<String, int>> baseline = baselineFile.existsSync()
      ? _readBaseline(baselineFile)
      : <String, Map<String, int>>{};
  final Map<String, Map<String, int>> current = _counts(violations);

  final List<String> regressions = <String>[];
  for (final entry in current.entries) {
    for (final rule in entry.value.entries) {
      final int allowed = baseline[entry.key]?[rule.key] ?? 0;
      if (rule.value > allowed) {
        regressions.add('${entry.key}: ${rule.value} ${rule.key} '
            '(baseline $allowed)');
      }
    }
  }

  if (list) {
    for (final Violation violation in violations) {
      stdout.writeln(violation);
    }
    if (violations.isEmpty) stdout.writeln('design_guard: nothing to list.');
  }

  if (regressions.isEmpty) {
    final int known = _total(current);
    final int allowed = _total(baseline);
    stdout.writeln('design_guard: no new off-system values '
        '($known known, $allowed allowed by the baseline).');
    return;
  }

  stderr.writeln('design_guard: off-system values were added.');
  for (final String regression in regressions) {
    stderr.writeln('  $regression');
  }
  stderr.writeln(
      '\nName a role instead, or run `dart run tool/design_guard.dart --update` '
      'after a migration lowers the count.');
  exitCode = 1;
}

List<Violation> _scan() {
  final List<Violation> found = <Violation>[];
  final List<File> files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((File f) => f.path.endsWith('.dart'))
      .toList()
    ..sort((File a, File b) => a.path.compareTo(b.path));

  for (final File file in files) {
    if (isExempt(file.path)) continue;
    final List<String> lines = file.readAsLinesSync();
    for (int i = 0; i < lines.length; i++) {
      final String text = lines[i];
      final String trimmed = text.trimLeft();
      if (trimmed.startsWith('//')) continue;
      for (final Rule rule in rules) {
        for (final RegExpMatch match in rule.pattern.allMatches(text)) {
          final String hit = match.group(0) ?? '';
          if (rule.id == 'raw-color' && hit == 'Colors.transparent') continue;
          found.add(Violation(file.path, i + 1, rule.id, hit));
        }
      }
    }
  }
  return found;
}

Map<String, Map<String, int>> _counts(List<Violation> violations) {
  final Map<String, Map<String, int>> counts = <String, Map<String, int>>{};
  for (final Violation violation in violations) {
    counts.putIfAbsent(violation.path, () => <String, int>{});
    counts[violation.path]![violation.rule] =
        (counts[violation.path]![violation.rule] ?? 0) + 1;
  }
  return counts;
}

Map<String, Map<String, int>> _readBaseline(File file) {
  final Map<String, dynamic> raw =
      json.decode(file.readAsStringSync()) as Map<String, dynamic>;
  return raw.map((String path, dynamic rules) =>
      MapEntry<String, Map<String, int>>(
          path,
          (rules as Map<String, dynamic>).map((String id, dynamic n) =>
              MapEntry<String, int>(id, n as int))));
}

int _total(Map<String, Map<String, int>> counts) => counts.values
    .expand((Map<String, int> rules) => rules.values)
    .fold<int>(0, (int a, int b) => a + b);
