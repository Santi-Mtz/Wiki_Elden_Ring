import 'package:flutter/material.dart';
import '../providers/ecosystem_state.dart';

class HighlightedText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle baseStyle;
  final Color highlightColor;
  final int? maxLines;
  final TextOverflow? overflow;

  HighlightedText({
    super.key,
    required dynamic text,
    required this.query,
    required this.baseStyle,
    required this.highlightColor,
    this.maxLines,
    this.overflow,
  }) : text = text?.toString() ?? '';

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty || !text.toLowerCase().contains(query.toLowerCase())) {
      return Text(
        text,
        style: baseStyle,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final spans = <InlineSpan>[];
    int start = 0;

    while (start < text.length) {
      final index = lowerText.indexOf(lowerQuery, start);
      if (index < 0) {
        spans.add(TextSpan(text: text.substring(start), style: baseStyle));
        break;
      }
      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index), style: baseStyle));
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + lowerQuery.length),
          style: baseStyle.copyWith(
            backgroundColor: highlightColor.withValues(alpha: 0.45),
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      start = index + lowerQuery.length;
    }

    return Text.rich(
      TextSpan(children: spans),
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

class CatalogSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String query;
  final int currentMatchIndex;
  final int totalMatches;
  final ValueChanged<String> onChanged;
  final VoidCallback onNextMatch;
  final VoidCallback onPrevMatch;
  final VoidCallback onClear;
  final EcosystemState state;

  const CatalogSearchBar({
    super.key,
    required this.controller,
    required this.query,
    required this.currentMatchIndex,
    required this.totalMatches,
    required this.onChanged,
    required this.onNextMatch,
    required this.onPrevMatch,
    required this.onClear,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasQuery = query.isNotEmpty;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: state.surfaceCardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hasQuery ? state.primaryAccent : state.cardBorderColor,
          width: hasQuery ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.find_in_page_outlined,
            color: hasQuery ? state.primaryAccent : Colors.grey,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: const TextStyle(fontSize: 13, color: Colors.white),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
                hintText: 'Buscar en la página...',
                hintStyle: TextStyle(fontSize: 12, color: Colors.grey),
                border: InputBorder.none,
              ),
            ),
          ),
          if (hasQuery) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: totalMatches == 0
                    ? Colors.red.withValues(alpha: 0.18)
                    : state.primaryAccent.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: totalMatches == 0
                      ? Colors.red.withValues(alpha: 0.5)
                      : state.primaryAccent.withValues(alpha: 0.6),
                  width: 0.8,
                ),
              ),
              child: Text(
                totalMatches == 0
                    ? '0 hallados'
                    : '${currentMatchIndex + 1} de $totalMatches',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: totalMatches == 0
                      ? const Color(0xFFEF9A9A)
                      : state.primaryAccent,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Coincidencia anterior',
              icon: const Icon(Icons.keyboard_arrow_up, size: 20),
              color: totalMatches == 0 ? Colors.grey : state.primaryAccent,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: totalMatches == 0 ? null : onPrevMatch,
            ),
            IconButton(
              tooltip: 'Siguiente coincidencia',
              icon: const Icon(Icons.keyboard_arrow_down, size: 20),
              color: totalMatches == 0 ? Colors.grey : state.primaryAccent,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: totalMatches == 0 ? null : onNextMatch,
            ),
            IconButton(
              tooltip: 'Limpiar buscador',
              icon: const Icon(Icons.close, size: 16, color: Colors.grey),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: onClear,
            ),
          ],
        ],
      ),
    );
  }
}
