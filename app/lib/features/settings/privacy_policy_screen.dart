import 'package:flutter/material.dart';

import '../../legal/privacy_policy_text.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('プライバシーポリシー')),
      body: const SafeArea(
        child: SelectionArea(
          child: _PrivacyPolicyBody(markdown: privacyPolicyMarkdown),
        ),
      ),
    );
  }
}

class _PrivacyPolicyBody extends StatelessWidget {
  const _PrivacyPolicyBody({required this.markdown});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: _buildBlocks(context, markdown),
    );
  }
}

List<Widget> _buildBlocks(BuildContext context, String markdown) {
  final lines = markdown.split('\n');
  final widgets = <Widget>[];
  var index = 0;

  while (index < lines.length) {
    final line = lines[index];
    if (line.trim().isEmpty) {
      index++;
      continue;
    }

    if (line.startsWith('# ')) {
      widgets.add(_Heading(level: 1, text: line.substring(2)));
      index++;
      continue;
    }

    if (line.startsWith('## ')) {
      widgets.add(_Heading(level: 2, text: line.substring(3)));
      index++;
      continue;
    }

    if (line.startsWith('### ')) {
      widgets.add(_Heading(level: 3, text: line.substring(4)));
      index++;
      continue;
    }

    if (_isTableLine(line)) {
      final tableLines = <String>[];
      while (index < lines.length && _isTableLine(lines[index])) {
        tableLines.add(lines[index]);
        index++;
      }
      widgets.add(_MarkdownTable(lines: tableLines));
      continue;
    }

    if (line.startsWith('- ')) {
      final bullets = <String>[];
      while (index < lines.length && lines[index].startsWith('- ')) {
        final bullet = StringBuffer(lines[index].substring(2));
        index++;
        while (index < lines.length &&
            lines[index].startsWith('  ') &&
            !lines[index].startsWith('  - ')) {
          bullet.write('\n${lines[index].trimLeft()}');
          index++;
        }
        bullets.add(bullet.toString());
      }
      widgets.add(_BulletList(items: bullets));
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
    widgets.add(_Paragraph(text: paragraph.toString()));
  }

  return widgets;
}

bool _isTableLine(String line) {
  final trimmed = line.trim();
  return trimmed.startsWith('|') && trimmed.endsWith('|');
}

class _Heading extends StatelessWidget {
  const _Heading({required this.level, required this.text});

  final int level;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final style = switch (level) {
      1 => textTheme.headlineSmall?.copyWith(
        color: colorScheme.primary,
        fontWeight: FontWeight.w800,
      ),
      2 => textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      _ => textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    };

    return Padding(
      padding: EdgeInsets.only(
        top: switch (level) {
          1 => 8,
          2 => 24,
          _ => 12,
        },
        bottom: level >= 3 ? 6 : 10,
      ),
      child: _InlineMarkdownText(text: text, style: style),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: _InlineMarkdownText(
        text: text,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

class _BulletList extends StatelessWidget {
  const _BulletList({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Icon(
                      Icons.circle,
                      size: 6,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _InlineMarkdownText(
                      text: item,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MarkdownTable extends StatelessWidget {
  const _MarkdownTable({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final rows = _parseRows();
    final colorScheme = Theme.of(context).colorScheme;
    final columnCount = rows.isEmpty ? 1 : rows.first.length;

    // 法的文書なので横スクロールに頼らない。画面幅に収めて折り返す。
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Table(
        border: TableBorder.all(color: colorScheme.outlineVariant),
        defaultVerticalAlignment: TableCellVerticalAlignment.top,
        columnWidths: <int, TableColumnWidth>{
          for (var i = 0; i < columnCount; i++) i: const FlexColumnWidth(),
        },
        children: [
          for (var rowIndex = 0; rowIndex < rows.length; rowIndex++)
            TableRow(
              decoration: BoxDecoration(
                color: rowIndex == 0
                    ? colorScheme.surfaceContainerHighest
                    : colorScheme.surface,
              ),
              children: [
                for (final cell in rows[rowIndex])
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: _InlineMarkdownText(
                      text: cell,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: rowIndex == 0 ? FontWeight.w800 : null,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  List<List<String>> _parseRows() {
    final rows = <List<String>>[];
    for (final line in lines) {
      final trimmed = line.trim();
      final cells = trimmed.substring(1, trimmed.length - 1).split('|');
      final row = [for (final cell in cells) cell.trim()];
      final isSeparator = row.every((cell) => RegExp(r'^-+$').hasMatch(cell));
      if (!isSeparator) {
        rows.add(row);
      }
    }
    return rows;
  }
}

class _InlineMarkdownText extends StatelessWidget {
  const _InlineMarkdownText({required this.text, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? DefaultTextStyle.of(context).style;
    return Text.rich(
      TextSpan(style: baseStyle, children: _spans(baseStyle)),
      softWrap: true,
    );
  }

  List<TextSpan> _spans(TextStyle baseStyle) {
    final spans = <TextSpan>[];
    var index = 0;
    final matches = RegExp(r'\*\*(.+?)\*\*').allMatches(text);
    for (final match in matches) {
      if (match.start > index) {
        spans.add(TextSpan(text: text.substring(index, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: baseStyle.copyWith(fontWeight: FontWeight.w800),
        ),
      );
      index = match.end;
    }
    if (index < text.length) {
      spans.add(TextSpan(text: text.substring(index)));
    }
    return spans;
  }
}
