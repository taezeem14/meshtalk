import 'dart:io';

/// Enforces minimum line coverage for `lib/core/` from an LCOV report.
///
/// Usage:
///   dart run tools/check_core_coverage.dart [coverage/lcov.info] [--min=90] [--markdown-out=coverage/summary.md]
void main(List<String> args) {
  var lcovPath = 'coverage/lcov.info';
  var minPercent = 90.0;
  String? markdownOutPath;

  for (final arg in args) {
    if (arg == '--help' || arg == '-h') {
      _printUsage();
      return;
    } else if (arg.startsWith('--min=')) {
      final raw = arg.substring('--min='.length);
      final parsed = double.tryParse(raw);
      if (parsed == null || parsed < 0 || parsed > 100) {
        stderr.writeln('Error: invalid --min value "$raw" (expected 0..100).');
        exitCode = 2;
        return;
      }
      minPercent = parsed;
    } else if (arg.startsWith('--markdown-out=')) {
      markdownOutPath = arg.substring('--markdown-out='.length);
    } else if (!arg.startsWith('-')) {
      lcovPath = arg;
    } else {
      stderr.writeln('Error: unknown argument "$arg".');
      _printUsage();
      exitCode = 2;
      return;
    }
  }

  final file = File(lcovPath);
  if (!file.existsSync()) {
    stderr.writeln('Error: LCOV file not found at "$lcovPath".');
    exitCode = 1;
    return;
  }

  final records = _parseLcov(file.readAsLinesSync());
  final allFiltered = records.where((r) => !_isGeneratedFile(r.path)).toList();
  final coreRecords = allFiltered.where((r) => _isCoreFile(r.path)).toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  final overallFound = allFiltered.fold<int>(0, (sum, r) => sum + r.linesFound);
  final overallHit = allFiltered.fold<int>(0, (sum, r) => sum + r.linesHit);
  final overallPct = overallFound > 0
      ? (overallHit / overallFound) * 100.0
      : 100.0;

  final coreFound = coreRecords.fold<int>(0, (sum, r) => sum + r.linesFound);
  final coreHit = coreRecords.fold<int>(0, (sum, r) => sum + r.linesHit);
  final corePct = coreFound > 0 ? (coreHit / coreFound) * 100.0 : null;

  final gatePassed = corePct == null || corePct >= minPercent;

  _printConsoleReport(
    lcovPath: lcovPath,
    minPercent: minPercent,
    overallHit: overallHit,
    overallFound: overallFound,
    overallPct: overallPct,
    coreRecords: coreRecords,
    coreHit: coreHit,
    coreFound: coreFound,
    corePct: corePct,
    gatePassed: gatePassed,
  );

  if (markdownOutPath != null && markdownOutPath.isNotEmpty) {
    final md = _buildMarkdownSummary(
      minPercent: minPercent,
      overallHit: overallHit,
      overallFound: overallFound,
      overallPct: overallPct,
      coreRecords: coreRecords,
      coreHit: coreHit,
      coreFound: coreFound,
      corePct: corePct,
      gatePassed: gatePassed,
    );
    final outFile = File(markdownOutPath);
    outFile.parent.createSync(recursive: true);
    outFile.writeAsStringSync(md);
  }

  if (!gatePassed) {
    stderr.writeln(
      'FAIL: lib/core/ coverage ${corePct.toStringAsFixed(2)}% is below '
      'the required minimum of ${minPercent.toStringAsFixed(1)}%.',
    );
    exitCode = 1;
  }
}

void _printUsage() {
  stdout.writeln(
    'Usage: dart run tools/check_core_coverage.dart '
    '[coverage/lcov.info] [--min=90] [--markdown-out=<path>]',
  );
}

class _FileCoverage {
  const _FileCoverage({
    required this.path,
    required this.linesFound,
    required this.linesHit,
  });

  final String path;
  final int linesFound;
  final int linesHit;

  double get percent =>
      linesFound > 0 ? (linesHit / linesFound) * 100.0 : 100.0;
}

List<_FileCoverage> _parseLcov(List<String> lines) {
  final results = <_FileCoverage>[];

  String? currentPath;
  int? lf;
  int? lh;
  var daFound = 0;
  var daHit = 0;

  void flush() {
    final path = currentPath;
    if (path != null) {
      results.add(
        _FileCoverage(
          path: path,
          linesFound: lf ?? daFound,
          linesHit: lh ?? daHit,
        ),
      );
    }
    currentPath = null;
    lf = null;
    lh = null;
    daFound = 0;
    daHit = 0;
  }

  for (final rawLine in lines) {
    final line = rawLine.trim();
    if (line.startsWith('SF:')) {
      currentPath = _normalizePath(line.substring(3));
      lf = null;
      lh = null;
      daFound = 0;
      daHit = 0;
    } else if (line.startsWith('DA:')) {
      final parts = line.substring(3).split(',');
      if (parts.length >= 2) {
        final hits = int.tryParse(parts[1]) ?? 0;
        daFound += 1;
        if (hits > 0) {
          daHit += 1;
        }
      }
    } else if (line.startsWith('LF:')) {
      lf = int.tryParse(line.substring(3));
    } else if (line.startsWith('LH:')) {
      lh = int.tryParse(line.substring(3));
    } else if (line == 'end_of_record') {
      flush();
    }
  }

  flush();
  return results;
}

String _normalizePath(String rawPath) {
  final slashPath = rawPath.replaceAll(r'\', '/');
  final libIndex = slashPath.indexOf('lib/');
  if (libIndex >= 0) {
    return slashPath.substring(libIndex);
  }
  return slashPath;
}

bool _isGeneratedFile(String normalizedPath) {
  return normalizedPath.endsWith('.g.dart') ||
      normalizedPath.endsWith('.freezed.dart') ||
      normalizedPath.startsWith('lib/l10n/generated/');
}

bool _isCoreFile(String normalizedPath) {
  return normalizedPath.startsWith('lib/core/') ||
      normalizedPath.contains('/lib/core/');
}

void _printConsoleReport({
  required String lcovPath,
  required double minPercent,
  required int overallHit,
  required int overallFound,
  required double overallPct,
  required List<_FileCoverage> coreRecords,
  required int coreHit,
  required int coreFound,
  required double? corePct,
  required bool gatePassed,
}) {
  stdout
    ..writeln('=== MeshTalk Core Coverage Report ===')
    ..writeln('Source: $lcovPath')
    ..writeln(
      'Overall: $overallHit / $overallFound lines '
      '(${overallPct.toStringAsFixed(2)}%)',
    )
    ..writeln();

  if (coreRecords.isEmpty || coreFound == 0) {
    stdout.writeln(
      'lib/core/: 0 executable lines detected '
      '(Phase 0 interfaces/stubs only) — gate PASSED.',
    );
    return;
  }

  stdout
    ..writeln(
      'File                                              Hit / Found   Coverage',
    )
    ..writeln(
      '--------------------------------------------------------------------------',
    );

  for (final record in coreRecords) {
    final paddedPath = record.path.length > 48
        ? '...${record.path.substring(record.path.length - 45)}'
        : record.path.padRight(48);
    final ratio = '${record.linesHit}/${record.linesFound}'.padLeft(11);
    final pct = '${record.percent.toStringAsFixed(1)}%'.padLeft(10);
    stdout.writeln('$paddedPath  $ratio  $pct');
  }

  final status = gatePassed ? 'PASS' : 'FAIL';
  stdout
    ..writeln(
      '--------------------------------------------------------------------------',
    )
    ..writeln(
      'lib/core/ total: $coreHit / $coreFound lines '
      '(${corePct!.toStringAsFixed(2)}%) | Minimum: ${minPercent.toStringAsFixed(1)}% | $status',
    );
}

String _buildMarkdownSummary({
  required double minPercent,
  required int overallHit,
  required int overallFound,
  required double overallPct,
  required List<_FileCoverage> coreRecords,
  required int coreHit,
  required int coreFound,
  required double? corePct,
  required bool gatePassed,
}) {
  final buffer = StringBuffer()
    ..writeln('## Test Coverage Summary')
    ..writeln()
    ..writeln('| Scope | Lines Hit | Lines Found | Coverage | Gate |')
    ..writeln('| --- | ---: | ---: | ---: | --- |')
    ..writeln(
      '| Overall (`lib/`, excl. generated) | $overallHit | $overallFound | '
      '${overallPct.toStringAsFixed(2)}% | Informational |',
    );

  if (corePct == null) {
    buffer
      ..writeln(
        '| `lib/core/` | 0 | 0 | N/A | PASS (Phase 0: no executable lines yet) |',
      )
      ..writeln();
    return buffer.toString();
  }

  final gateLabel = gatePassed
      ? 'PASS (>= ${minPercent.toStringAsFixed(0)}%)'
      : 'FAIL (< ${minPercent.toStringAsFixed(0)}%)';

  buffer
    ..writeln(
      '| `lib/core/` | $coreHit | $coreFound | '
      '${corePct.toStringAsFixed(2)}% | $gateLabel |',
    )
    ..writeln()
    ..writeln('<details>')
    ..writeln(
      '<summary><code>lib/core/</code> per-file breakdown (${coreRecords.length} files)</summary>',
    )
    ..writeln()
    ..writeln('| File | Hit | Found | Coverage |')
    ..writeln('| --- | ---: | ---: | ---: |');

  for (final record in coreRecords) {
    buffer.writeln(
      '| `${record.path}` | ${record.linesHit} | ${record.linesFound} | '
      '${record.percent.toStringAsFixed(1)}% |',
    );
  }

  buffer
    ..writeln()
    ..writeln('</details>')
    ..writeln();

  return buffer.toString();
}
