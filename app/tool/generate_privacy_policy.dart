import 'dart:convert';
import 'dart:io';

void main() {
  final appDirectory = Directory.current.path.endsWith('/app')
      ? Directory.current
      : Directory('${Directory.current.path}/app');
  final rootDirectory = appDirectory.parent;
  final source = File('${rootDirectory.path}/docs/privacy-policy.md');
  final markdown = source.readAsStringSync();

  final dartOutput = File(
    '${appDirectory.path}/lib/legal/privacy_policy_text.dart',
  );
  dartOutput.parent.createSync(recursive: true);
  dartOutput.writeAsStringSync(
    '// GENERATED CODE - DO NOT MODIFY BY HAND\n\n'
    'const String privacyPolicyMarkdown = ${jsonEncode(markdown)};\n',
  );

  final htmlOutput = File('${rootDirectory.path}/docs/privacy-policy.html');
  htmlOutput.writeAsStringSync(_htmlFromMarkdown(markdown));
}

String _htmlFromMarkdown(String markdown) {
  final body = _renderBlocks(markdown.split('\n'));
  return '''
<!doctype html>
<html lang="ja">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>SCURRIGO プライバシーポリシー</title>
  <style>
    :root {
      color-scheme: light dark;
      --background: #fbfdf8;
      --surface: #ffffff;
      --text: #191c19;
      --muted: #43483f;
      --border: #c3c8be;
      --primary: #2f8f6b;
    }
    @media (prefers-color-scheme: dark) {
      :root {
        --background: #111411;
        --surface: #1b1f1b;
        --text: #e2e4de;
        --muted: #c3c8be;
        --border: #43483f;
        --primary: #8bd8b6;
      }
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      background: var(--background);
      color: var(--text);
      font-family: -apple-system, BlinkMacSystemFont, "Helvetica Neue", sans-serif;
      line-height: 1.75;
    }
    main {
      width: min(880px, calc(100% - 32px));
      margin: 0 auto;
      padding: 40px 0 56px;
    }
    h1 {
      margin: 0 0 24px;
      color: var(--primary);
      font-size: clamp(28px, 5vw, 40px);
      line-height: 1.25;
    }
    h2 {
      margin: 36px 0 12px;
      font-size: 22px;
      line-height: 1.35;
    }
    h3 {
      margin: 24px 0 8px;
      font-size: 17px;
      line-height: 1.4;
    }
    p { margin: 0 0 16px; }
    ul {
      margin: 0 0 18px;
      padding-left: 1.4em;
    }
    li { margin: 6px 0; }
    table {
      width: 100%;
      margin: 18px 0 22px;
      border-collapse: collapse;
      background: var(--surface);
    }
    th, td {
      border: 1px solid var(--border);
      padding: 10px 12px;
      text-align: left;
      vertical-align: top;
    }
    th {
      color: var(--text);
      font-weight: 700;
    }
    strong { font-weight: 700; }
    .muted { color: var(--muted); }
  </style>
</head>
<body>
  <main>
$body
  </main>
</body>
</html>
''';
}

String _renderBlocks(List<String> lines) {
  final html = StringBuffer();
  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }

    if (line.startsWith('# ')) {
      html.writeln('    <h1>${_inline(line.substring(2))}</h1>');
      index++;
      continue;
    }

    if (line.startsWith('## ')) {
      html.writeln('    <h2>${_inline(line.substring(3))}</h2>');
      index++;
      continue;
    }

    if (line.startsWith('### ')) {
      html.writeln('    <h3>${_inline(line.substring(4))}</h3>');
      index++;
      continue;
    }

    if (_isTableLine(line)) {
      final tableLines = <String>[];
      while (index < lines.length && _isTableLine(lines[index])) {
        tableLines.add(lines[index]);
        index++;
      }
      html.write(_renderTable(tableLines));
      continue;
    }

    if (line.startsWith('- ')) {
      html.writeln('    <ul>');
      while (index < lines.length && lines[index].startsWith('- ')) {
        final bullet = StringBuffer(lines[index].substring(2));
        index++;
        while (index < lines.length &&
            lines[index].startsWith('  ') &&
            !lines[index].startsWith('  - ')) {
          bullet.write('\n${lines[index].trimLeft()}');
          index++;
        }
        html.writeln('      <li>${_inline(bullet.toString())}</li>');
      }
      html.writeln('    </ul>');
      continue;
    }

    final paragraph = StringBuffer(line);
    index++;
    while (index < lines.length &&
        lines[index].trim().isNotEmpty &&
        !lines[index].startsWith('#') &&
        !lines[index].startsWith('- ') &&
        !_isTableLine(lines[index])) {
      paragraph.write('\n${lines[index]}');
      index++;
    }
    html.writeln('    <p>${_inline(paragraph.toString())}</p>');
  }

  return html.toString();
}

bool _isTableLine(String line) {
  final trimmed = line.trim();
  return trimmed.startsWith('|') && trimmed.endsWith('|');
}

String _renderTable(List<String> lines) {
  final rows = [
    for (final line in lines)
      [
        for (final cell
            in line.trim().substring(1, line.trim().length - 1).split('|'))
          cell.trim(),
      ],
  ];
  final html = StringBuffer('    <table>\n');
  for (var index = 0; index < rows.length; index++) {
    final row = rows[index];
    final isSeparator = row.every((cell) => RegExp(r'^-+$').hasMatch(cell));
    if (isSeparator) {
      continue;
    }
    final tag = index == 0 ? 'th' : 'td';
    html.writeln('      <tr>');
    for (final cell in row) {
      html.writeln('        <$tag>${_inline(cell)}</$tag>');
    }
    html.writeln('      </tr>');
  }
  html.writeln('    </table>');
  return html.toString();
}

String _inline(String text) {
  final escaped = const HtmlEscape().convert(text).replaceAll('\n', '<br>');
  return escaped.replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (match) {
    return '<strong>${match.group(1)}</strong>';
  });
}
