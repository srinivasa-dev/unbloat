import 'package:material_ui/material_ui.dart';

import '../../theme/unbloat_theme.dart';

/// Clean, zero-dependency offline renderer for Unbloat's bundled legal Markdown
/// documents (`disclaimer.md`, `privacy.md`, `terms.md`) so users never see raw
/// `#`, `**`, or backtick syntax.
class FormattedLegalText extends StatelessWidget {
  const FormattedLegalText({
    super.key,
    required this.content,
    this.isPlainLicense = false,
  });

  final String content;
  final bool isPlainLicense;

  @override
  Widget build(BuildContext context) {
    final uc = context.uc;

    if (isPlainLicense) {
      return SelectableText(
        content,
        style: TextStyle(
          fontFamily: 'SF Mono',
          fontFamilyFallback: const ['Menlo', 'monospace'],
          fontSize: 12,
          height: 1.55,
          color: uc.textPrimary,
        ),
      );
    }

    final lines = content.replaceAll('\r\n', '\n').split('\n');
    final widgets = <Widget>[];
    final paragraphBuffer = <String>[];
    var inCodeBlock = false;
    final codeBuffer = <String>[];

    void flushParagraph() {
      if (paragraphBuffer.isEmpty) return;
      final text = paragraphBuffer.join(' ').trim();
      paragraphBuffer.clear();
      if (text.isEmpty) return;
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SelectableText.rich(
            _buildInlineSpans(
              text,
              baseStyle: TextStyle(
                fontSize: 13.5,
                height: 1.6,
                color: uc.textPrimary,
              ),
              uc: uc,
            ),
          ),
        ),
      );
    }

    void flushCode() {
      if (codeBuffer.isEmpty) return;
      final text = codeBuffer.join('\n');
      codeBuffer.clear();
      widgets.add(
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: uc.codeBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: uc.border),
          ),
          child: SelectableText(
            text,
            style: TextStyle(
              fontFamily: 'SF Mono',
              fontFamilyFallback: const ['Menlo', 'monospace'],
              fontSize: 12,
              height: 1.5,
              color: uc.textPrimary,
            ),
          ),
        ),
      );
    }

    for (final rawLine in lines) {
      final line = rawLine.trimRight();
      final trimmed = line.trim();

      if (trimmed.startsWith('```')) {
        flushParagraph();
        if (inCodeBlock) {
          flushCode();
          inCodeBlock = false;
        } else {
          inCodeBlock = true;
        }
        continue;
      }

      if (inCodeBlock) {
        codeBuffer.add(line);
        continue;
      }

      if (trimmed.isEmpty) {
        flushParagraph();
        continue;
      }

      if (trimmed.startsWith('# ')) {
        flushParagraph();
        widgets.add(
          Padding(
            padding: EdgeInsets.only(top: widgets.isEmpty ? 0 : 10, bottom: 14),
            child: SelectableText(
              trimmed.substring(2).trim(),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: uc.textPrimary,
              ),
            ),
          ),
        );
        continue;
      }

      if (trimmed.startsWith('## ')) {
        flushParagraph();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 8),
            child: SelectableText(
              trimmed.substring(3).trim(),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: uc.textPrimary,
              ),
            ),
          ),
        );
        continue;
      }

      if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        flushParagraph();
        final body = trimmed.substring(2).trim();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 10),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: uc.textMuted,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: SelectableText.rich(
                    _buildInlineSpans(
                      body,
                      baseStyle: TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        color: uc.textPrimary,
                      ),
                      uc: uc,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      final numbered = RegExp(r'^(\d+)\.\s+(.+)$').firstMatch(trimmed);
      if (numbered != null) {
        flushParagraph();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    '${numbered.group(1)}.',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.55,
                      color: uc.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  child: SelectableText.rich(
                    _buildInlineSpans(
                      numbered.group(2)!,
                      baseStyle: TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        color: uc.textPrimary,
                      ),
                      uc: uc,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // Standalone file path or shell command lines inside legal docs
      if (trimmed.startsWith('~/') ||
          trimmed.startsWith('lsof ') ||
          trimmed.startsWith('/Library/')) {
        flushParagraph();
        codeBuffer.add(trimmed);
        flushCode();
        continue;
      }

      // Metadata lines like "Last updated: ..." or "App: ..."
      final metaMatch = RegExp(
        r'^(Last updated|App|Developer|Product|Repository):\s*(.+)$',
      ).firstMatch(trimmed);
      if (metaMatch != null && widgets.length <= 5) {
        flushParagraph();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: SelectableText.rich(
              TextSpan(
                style: TextStyle(fontSize: 12.5, color: uc.textMuted),
                children: [
                  TextSpan(
                    text: '${metaMatch.group(1)}: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: metaMatch.group(2)),
                ],
              ),
            ),
          ),
        );
        continue;
      }

      paragraphBuffer.add(trimmed);
    }

    flushParagraph();
    flushCode();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  TextSpan _buildInlineSpans(
    String text, {
    required TextStyle baseStyle,
    required UnbloatColors uc,
  }) {
    final spans = <InlineSpan>[];
    final tokenRegex = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`)');
    var cursor = 0;

    for (final match in tokenRegex.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(
          TextSpan(
            text: ' ${token.substring(1, token.length - 1)} ',
            style: TextStyle(
              fontFamily: 'SF Mono',
              fontFamilyFallback: const ['Menlo', 'monospace'],
              fontSize: (baseStyle.fontSize ?? 13.5) - 1.2,
              backgroundColor: uc.codeBg,
              color: uc.textPrimary,
            ),
          ),
        );
      }
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return TextSpan(style: baseStyle, children: spans);
  }
}
