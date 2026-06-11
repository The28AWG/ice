import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

enum DocIssueKind {
  missingDoc,
  shortSummary,
  missingRfc,
  missingTestLink,
}

enum DocIssueSeverity { error, warning, info }

final class DocIssue {
  const DocIssue({
    required this.kind,
    required this.severity,
    required this.file,
    required this.line,
    required this.name,
    required this.message,
    this.hint,
  });

  final DocIssueKind kind;
  final DocIssueSeverity severity;
  final String file;
  final int line;
  final String name;
  final String message;
  final String? hint;
}

final class DocCoverageConfig {
  DocCoverageConfig({
    required this.publicEntry,
    required this.rfcModules,
    required this.rfcExempt,
    required this.excludePaths,
    required this.skipPrivate,
    required this.checkFields,
    required this.lightTouchPaths,
    required this.summaryMinLength,
    required this.rfcPattern,
    required this.testPathPattern,
    required this.severityByKind,
  });

  factory DocCoverageConfig.load(String path) {
    final raw = loadYaml(File(path).readAsStringSync()) as YamlMap;
    final req = raw['requirements'] as YamlMap? ?? YamlMap();
    final sev = raw['severity'] as YamlMap? ?? YamlMap();
    return DocCoverageConfig(
      publicEntry: raw['public_entry'] as String,
      rfcModules: _stringList(raw['rfc_modules']),
      rfcExempt: _stringList(raw['rfc_exempt']),
      excludePaths: _stringList(raw['exclude_paths']),
      skipPrivate: raw['skip_private'] as bool? ?? true,
      checkFields: raw['check_fields'] as bool? ?? false,
      lightTouchPaths: _stringList(raw['light_touch_paths']),
      summaryMinLength: req['summary_min_length'] as int? ?? 12,
      rfcPattern: req['rfc_pattern'] as String? ?? 'RFC 8445',
      testPathPattern:
          req['test_path_pattern'] as String? ?? r'test/(spec|unit)/',
      severityByKind: {
        DocIssueKind.missingDoc: _parseSeverity(sev['missing_doc'], 'error'),
        DocIssueKind.shortSummary: _parseSeverity(
          sev['short_summary'],
          'warning',
        ),
        DocIssueKind.missingRfc: _parseSeverity(sev['missing_rfc'], 'warning'),
        DocIssueKind.missingTestLink: _parseSeverity(
          sev['missing_test_link'],
          'info',
        ),
      },
    );
  }

  final String publicEntry;
  final List<String> rfcModules;
  final List<String> rfcExempt;
  final List<String> excludePaths;
  final bool skipPrivate;
  final bool checkFields;
  final List<String> lightTouchPaths;
  final int summaryMinLength;
  final String rfcPattern;
  final String testPathPattern;
  final Map<DocIssueKind, DocIssueSeverity> severityByKind;

  bool requiresRfc(String posixPath) {
    for (final prefix in rfcExempt) {
      if (posixPath.startsWith(prefix)) {
        return false;
      }
    }
    for (final prefix in rfcModules) {
      if (posixPath.startsWith(prefix)) {
        return true;
      }
    }
    return false;
  }

  bool isExcluded(String posixPath) {
    for (final excluded in excludePaths) {
      if (posixPath == excluded || posixPath.startsWith(excluded)) {
        return true;
      }
    }
    return false;
  }

  bool isLightTouch(String posixPath) => lightTouchPaths.contains(posixPath);

  bool hasRfcReference(String doc) =>
      doc.contains(rfcPattern) ||
      doc.contains('RFC 5389') ||
      RegExp(r'§\d').hasMatch(doc);

  static List<String> _stringList(Object? value) {
    if (value is! YamlList) {
      return const [];
    }
    return value.map((e) => e.toString()).toList();
  }

  static DocIssueSeverity _parseSeverity(Object? value, String fallback) {
    final name = value?.toString() ?? fallback;
    return DocIssueSeverity.values.firstWhere(
      (s) => s.name == name,
      orElse: () => DocIssueSeverity.warning,
    );
  }
}

/// Публичный символ без собственного dartdoc (наследует от класса).
final class DocCoverageSymbol {
  const DocCoverageSymbol({
    required this.file,
    required this.line,
    required this.name,
    required this.qualifiedName,
  });

  final String file;
  final int line;
  final String name;
  final String qualifiedName;
}

final class DocCoverageReport {
  const DocCoverageReport({
    required this.scanned,
    required this.documented,
    required this.withRfc,
    required this.withTestLink,
    required this.autoTestLinked,
    required this.issues,
    required this.inheritedOnly,
  });

  final int scanned;
  final int documented;
  final int withRfc;
  final int withTestLink;
  final int autoTestLinked;
  final List<DocIssue> issues;
  final List<DocCoverageSymbol> inheritedOnly;
}

final class DocCoverageChecker {
  DocCoverageChecker({
    required this.root,
    required this.config,
  });

  final String root;
  final DocCoverageConfig config;

  Future<DocCoverageReport> run() async {
    final exported = _exportedLibPaths();
    final testIndex = _buildTestIndex();
    final issues = <DocIssue>[];
    final inheritedOnly = <DocCoverageSymbol>[];
    var scanned = 0;
    var documented = 0;
    var withRfc = 0;
    var withTestLink = 0;
    var autoTestLinked = 0;

    final collection = AnalysisContextCollection(
      includedPaths: [p.join(root, 'lib')],
      resourceProvider: PhysicalResourceProvider.INSTANCE,
    );

    for (final libPath in exported) {
      final abs = p.join(root, libPath);
      if (!File(abs).existsSync()) {
        continue;
      }
      final context = collection.contextFor(abs);
      final result = await context.currentSession.getResolvedUnit(abs);
      if (result is! ResolvedUnitResult) {
        continue;
      }
      final posix = p.posix.normalize(libPath);
      if (config.isExcluded(posix)) {
        continue;
      }
      final requiresRfc = config.requiresRfc(posix);
      final lightTouch = config.isLightTouch(posix);
      final lineInfo = result.lineInfo;
      String? enclosingClassDoc;
      var enclosingClassHasRfc = false;
      final visitor = _ApiDocVisitor(
        file: posix,
        lineInfo: lineInfo,
        skipPrivate: config.skipPrivate,
        checkFields: config.checkFields && !lightTouch,
        methodsOnly: lightTouch,
        onClassDoc: (doc) {
          enclosingClassDoc = doc;
          enclosingClassHasRfc = doc != null && config.hasRfcReference(doc);
        },
        onMember: (member) {
          scanned++;
          final inheritedDoc = member.kind == _ApiMemberKind.method
              ? enclosingClassDoc
              : null;
          final doc = member.docText ?? inheritedDoc;
          final summary = member.summary ?? _firstLine(inheritedDoc);
          if (doc == null || summary == null || summary.isEmpty) {
            issues.add(
              _issue(
                DocIssueKind.missingDoc,
                member,
                'Нет dartdoc',
                _hintFor(member, testIndex, requiresRfc),
              ),
            );
            return;
          }
          if (member.docText != null) {
            documented++;
          } else {
            inheritedOnly.add(
              DocCoverageSymbol(
                file: member.file,
                line: member.line,
                name: member.name,
                qualifiedName: member.qualifiedName,
              ),
            );
          }
          if (summary.length < config.summaryMinLength) {
            issues.add(
              _issue(
                DocIssueKind.shortSummary,
                member,
                'Краткое описание короче ${config.summaryMinLength} символов',
                null,
              ),
            );
          }
          final needsRfc = requiresRfc && member.kind != _ApiMemberKind.method;
          final hasRfc = config.hasRfcReference(doc) || enclosingClassHasRfc;
          if (needsRfc && !hasRfc) {
            issues.add(
              _issue(
                DocIssueKind.missingRfc,
                member,
                'Нет ссылки на ${config.rfcPattern}',
                _rfcHint(member),
              ),
            );
          } else if (requiresRfc && hasRfc) {
            withRfc++;
          }
          final hasTestInDoc = RegExp(
            config.testPathPattern,
          ).hasMatch(doc);
          final autoTests = testIndex[member.name] ?? const <String>[];
          if (hasTestInDoc) {
            withTestLink++;
          } else if (autoTests.isNotEmpty) {
            autoTestLinked++;
          } else if (_shouldRequireTestLink(member)) {
            issues.add(
              _issue(
                DocIssueKind.missingTestLink,
                member,
                'Нет ссылки на тест и символ не найден в test/spec|unit',
                'Tests: ${autoTests.isEmpty ? 'test/spec/rfc_<section>_test.dart' : autoTests.first}',
              ),
            );
          }
        },
      );
      result.unit.accept(visitor);
    }

    return DocCoverageReport(
      scanned: scanned,
      documented: documented,
      withRfc: withRfc,
      withTestLink: withTestLink,
      autoTestLinked: autoTestLinked,
      issues: issues,
      inheritedOnly: inheritedOnly,
    );
  }

  DocIssue _issue(
    DocIssueKind kind,
    _ApiMember member,
    String message,
    String? hint,
  ) => DocIssue(
    kind: kind,
    severity: config.severityByKind[kind] ?? DocIssueSeverity.warning,
    file: member.file,
    line: member.line,
    name: member.qualifiedName,
    message: message,
    hint: hint,
  );

  bool _shouldRequireTestLink(_ApiMember member) =>
      member.kind == _ApiMemberKind.function;

  static String? _firstLine(String? doc) {
    if (doc == null || doc.isEmpty) {
      return null;
    }
    return doc.split('\n').first.trim();
  }

  String? _hintFor(
    _ApiMember member,
    Map<String, List<String>> testIndex,
    bool requiresRfc,
  ) {
    final tests = testIndex[member.name];
    final testLine = tests == null || tests.isEmpty
        ? 'Tests: test/spec/rfc_<section>_test.dart'
        : 'Tests: ${tests.first}';
    final rfc = requiresRfc ? _rfcHint(member) : null;
    return [?rfc, testLine].join('\n');
  }

  String _rfcHint(_ApiMember member) {
    final section = _guessSectionFromTests(member.name);
    if (section == null) {
      return 'RFC 8445 §X.Y.Z — https://datatracker.ietf.org/doc/html/rfc8445#section-X.Y.Z';
    }
    final anchor = section.replaceAll('§', '').replaceAll('.', '-');
    return 'RFC 8445 $section — '
        'https://datatracker.ietf.org/doc/html/rfc8445#section-$anchor';
  }

  String? _guessSectionFromTests(String name) {
    for (final file in Directory(p.join(root, 'test/spec')).listSync()) {
      if (file is! File || !file.path.endsWith('_test.dart')) {
        continue;
      }
      final content = file.readAsStringSync();
      if (!content.contains(name)) {
        continue;
      }
      final base = p.basenameWithoutExtension(file.path);
      if (!base.startsWith('rfc_')) {
        continue;
      }
      final parts = base.replaceFirst('rfc_', '').split('_');
      final nums = <String>[];
      for (final part in parts) {
        if (RegExp(r'^\d+$').hasMatch(part)) {
          nums.add(part);
        } else {
          break;
        }
      }
      if (nums.isEmpty) {
        continue;
      }
      return '§${nums.join('.')}';
    }
    return null;
  }

  List<String> _exportedLibPaths() {
    final entry = File(p.join(root, config.publicEntry));
    final libDir = p.dirname(config.publicEntry);
    final paths = <String>{};
    for (final line in entry.readAsLinesSync()) {
      final match = RegExp(r"export '([^']+)'").firstMatch(line);
      if (match != null) {
        paths.add(p.posix.join(libDir, match.group(1)!));
      }
    }
    return paths.toList()..sort();
  }

  Map<String, List<String>> _buildTestIndex() {
    final index = <String, List<String>>{};
    for (final dirName in ['test/spec', 'test/unit']) {
      final dir = Directory(p.join(root, dirName));
      if (!dir.existsSync()) {
        continue;
      }
      for (final entity in dir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) {
          continue;
        }
        final rel = p.posix.normalize(
          p.relative(entity.path, from: root),
        );
        final content = entity.readAsStringSync();
        final idPattern = RegExp(r'\b([a-z][a-zA-Z0-9_]*)\b');
        for (final match in idPattern.allMatches(content)) {
          final id = match.group(1)!;
          index.putIfAbsent(id, () => []).add(rel);
        }
      }
    }
    for (final entry in index.entries) {
      entry.value.sort();
    }
    return index;
  }
}

enum _ApiMemberKind { classDecl, enumDecl, method, function, field }

final class _ApiMember {
  const _ApiMember({
    required this.file,
    required this.line,
    required this.name,
    required this.qualifiedName,
    required this.kind,
    required this.docText,
    required this.summary,
  });

  final String file;
  final int line;
  final String name;
  final String qualifiedName;
  final _ApiMemberKind kind;
  final String? docText;
  final String? summary;
}

final class _ApiDocVisitor extends RecursiveAstVisitor<void> {
  _ApiDocVisitor({
    required this.file,
    required this.lineInfo,
    required this.skipPrivate,
    required this.checkFields,
    required this.methodsOnly,
    required this.onClassDoc,
    required this.onMember,
  });

  final String file;
  final LineInfo lineInfo;
  final bool skipPrivate;
  final bool checkFields;
  final bool methodsOnly;
  final void Function(String? doc) onClassDoc;
  final void Function(_ApiMember member) onMember;

  String? _className;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final name = node.namePart.typeName.lexeme;
    if (!_isPublic(name)) {
      return;
    }
    final classDoc = _readDoc(node)?.$1;
    onClassDoc(classDoc);
    if (!methodsOnly) {
      _emit(name, name, _ApiMemberKind.classDecl, node);
    }
    final previous = _className;
    _className = name;
    super.visitClassDeclaration(node);
    _className = previous;
    onClassDoc(null);
  }

  @override
  void visitEnumDeclaration(EnumDeclaration node) {
    final name = node.namePart.typeName.lexeme;
    if (!_isPublic(name)) {
      return;
    }
    onClassDoc(_readDoc(node)?.$1);
    _emit(name, name, _ApiMemberKind.enumDecl, node);
    final previous = _className;
    _className = name;
    super.visitEnumDeclaration(node);
    _className = previous;
    onClassDoc(null);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    final name = node.name.lexeme;
    if (!_isPublic(name)) {
      return;
    }
    _emit(name, name, _ApiMemberKind.function, node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final name = node.name.lexeme;
    if (!_isPublic(name) || _className == null) {
      return;
    }
    if (node.isOperator) {
      return;
    }
    final qualified = '$_className.$name';
    _emit(name, qualified, _ApiMemberKind.method, node);
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    if (!checkFields || _className == null) {
      return;
    }
    for (final variable in node.fields.variables) {
      final name = variable.name.lexeme;
      if (!_isPublic(name)) {
        continue;
      }
      _emit(name, '$_className.$name', _ApiMemberKind.field, node);
    }
  }

  void _emit(
    String name,
    String qualified,
    _ApiMemberKind kind,
    AnnotatedNode node,
  ) {
    final doc = _readDoc(node);
    onMember(
      _ApiMember(
        file: file,
        line: lineInfo.getLocation(node.offset).lineNumber,
        name: name,
        qualifiedName: qualified,
        kind: kind,
        docText: doc?.$1,
        summary: doc?.$2,
      ),
    );
  }

  (String, String)? _readDoc(AnnotatedNode node) {
    final comment = node.documentationComment;
    if (comment == null) {
      return null;
    }
    final lines = <String>[];
    for (final token in comment.tokens) {
      var line = token.lexeme;
      if (line.startsWith('///')) {
        line = line.replaceFirst('///', '');
      } else if (line.startsWith('/**')) {
        line = line.replaceFirst('/**', '');
      }
      if (line.endsWith('*/')) {
        line = line.replaceFirst(RegExp(r'\*/$'), '');
      }
      lines.add(line.trimLeft());
    }
    final text = lines.join('\n').trim();
    final summary = lines.isEmpty ? '' : lines.first.trim();
    if (text.isEmpty) {
      return null;
    }
    return (text, summary);
  }

  bool _isPublic(String name) => !skipPrivate || !name.startsWith('_');
}

String formatConsoleReport(DocCoverageReport report) {
  final buffer = StringBuffer()
    ..writeln('Documentation coverage')
    ..writeln('=======================')
    ..writeln('Scanned public API elements: ${report.scanned}')
    ..writeln(
      'With dartdoc: ${report.documented} '
      '(${_pct(report.documented, report.scanned)})',
    )
    ..writeln(
      'With RFC 8445 (protocol modules): ${report.withRfc}',
    )
    ..writeln(
      'With explicit test link: ${report.withTestLink} '
      '(auto-linked: ${report.autoTestLinked})',
    )
    ..writeln();

  final grouped = <DocIssueSeverity, List<DocIssue>>{};
  for (final issue in report.issues) {
    grouped.putIfAbsent(issue.severity, () => []).add(issue);
  }
  for (final severity in DocIssueSeverity.values) {
    final items = grouped[severity];
    if (items == null || items.isEmpty) {
      continue;
    }
    buffer.writeln('${severity.name.toUpperCase()} (${items.length})');
    for (final issue in items) {
      buffer
        ..writeln('  ${issue.file}:${issue.line} ${issue.name}')
        ..writeln('    ${issue.message}');
      if (issue.hint != null) {
        for (final hintLine in issue.hint!.split('\n')) {
          buffer.writeln('    → $hintLine');
        }
      }
    }
    buffer.writeln();
  }
  return buffer.toString();
}

String formatMarkdownReport(DocCoverageReport report) {
  final buffer = StringBuffer()
    ..writeln('# Documentation coverage report')
    ..writeln()
    ..writeln('| Metric | Value |')
    ..writeln('|--------|------:|')
    ..writeln('| Scanned | ${report.scanned} |')
    ..writeln('| Documented | ${report.documented} |')
    ..writeln('| RFC linked | ${report.withRfc} |')
    ..writeln('| Test linked (explicit) | ${report.withTestLink} |')
    ..writeln('| Test linked (auto) | ${report.autoTestLinked} |')
    ..writeln();

  for (final severity in DocIssueSeverity.values) {
    final items = report.issues
        .where((i) => i.severity == severity)
        .toList();
    if (items.isEmpty) {
      continue;
    }
    buffer
      ..writeln('## ${severity.name}')
      ..writeln()
      ..writeln('| Location | Symbol | Issue | Hint |')
      ..writeln('|----------|--------|-------|------|');
    for (final issue in items) {
      final hint = (issue.hint ?? '').replaceAll('|', '\\|').replaceAll(
        '\n',
        '<br>',
      );
      buffer.writeln(
        '| `${issue.file}:${issue.line}` | `${issue.name}` | '
        '${issue.message} | $hint |',
      );
    }
    buffer.writeln();
  }
  return buffer.toString();
}

int _pct(int part, int total) =>
    total == 0 ? 0 : ((part * 100) / total).round();
