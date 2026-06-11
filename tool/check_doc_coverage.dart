import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

import 'doc_coverage_lib.dart';

Future<void> main(List<String> args) async {
  final parser = ArgParser()
    ..addFlag('help', abbr: 'h', negatable: false)
    ..addOption(
      'config',
      defaultsTo: 'tool/doc_coverage.yaml',
      help: 'Path to doc coverage config',
    )
    ..addOption(
      'report',
      allowed: ['console', 'markdown'],
      defaultsTo: 'console',
    )
    ..addOption(
      'fail-on',
      allowed: ['none', 'error', 'warning', 'info'],
      defaultsTo: 'none',
      help: 'Exit code 1 if issues at or above this severity exist',
    )
    ..addFlag(
      'list-inherited',
      help: 'List symbols documented only via enclosing class dartdoc',
    );

  final results = parser.parse(args);
  if (results.flag('help')) {
    stdout
      ..writeln('Usage: dart run tool/check_doc_coverage.dart [options]')
      ..writeln(parser.usage);
    return;
  }

  final root = Directory.current.absolute.path;
  final configPath = p.join(root, results.option('config')!);
  final config = DocCoverageConfig.load(configPath);
  final report = await DocCoverageChecker(root: root, config: config).run();

  if (results.flag('list-inherited')) {
    for (final member in report.inheritedOnly) {
      stdout.writeln(
        '${member.file}:${member.line} ${member.qualifiedName}',
      );
    }
    stdout.writeln('Total inherited-only: ${report.inheritedOnly.length}');
  } else {
    final output = results.option('report') == 'markdown'
        ? formatMarkdownReport(report)
        : formatConsoleReport(report);
    stdout.write(output);
  }

  final failOn = results.option('fail-on')!;
  if (failOn != 'none') {
    final threshold = _severityRank(_parseSeverity(failOn));
    final hasFailure = report.issues.any(
      (issue) => _severityRank(issue.severity) >= threshold,
    );
    if (hasFailure) {
      exitCode = 1;
    }
  }
}

DocIssueSeverity _parseSeverity(String name) => switch (name) {
  'error' => DocIssueSeverity.error,
  'warning' => DocIssueSeverity.warning,
  'info' => DocIssueSeverity.info,
  _ => DocIssueSeverity.info,
};

int _severityRank(DocIssueSeverity severity) => switch (severity) {
  DocIssueSeverity.error => 3,
  DocIssueSeverity.warning => 2,
  DocIssueSeverity.info => 1,
};
