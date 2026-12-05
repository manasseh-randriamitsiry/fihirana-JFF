import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/core/design_system/components/app_sheet.dart';
import 'package:fihirana/features/bible/presentation/controllers/bible_controller.dart';
import 'package:fihirana/features/bible/presentation/controllers/bible_highlight_controller.dart';
import 'package:fihirana/features/bible/domain/entities/bible_highlight.dart';
import 'package:fihirana/l10n/app_localizations.dart';
import 'package:fihirana/shared/widgets/common/app_ui.dart';

/// The verses a reader has marked.
///
/// It reads like the rest of the register: a group head per book, ruled rows on
/// the second paper step, and the reader's own typeface. The one colour that
/// stays literal is the highlighter swatch, because that colour is the user's
/// mark, not the app's palette.
class BibleHighlightsPage extends StatefulWidget {
  const BibleHighlightsPage({super.key});

  @override
  State<BibleHighlightsPage> createState() => _BibleHighlightsPageState();
}

class _BibleHighlightsPageState extends State<BibleHighlightsPage> {
  final BibleController bibleController = Get.find<BibleController>();
  late final BibleHighlightController highlightController;

  @override
  void initState() {
    super.initState();
    highlightController = Get.find<BibleHighlightController>();
    highlightController.loadAllUserHighlights();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: Icons.arrow_back_ios_new_rounded,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l10n.savedVerses),
      ),
      body: Obx(() {
        final highlights = highlightController.allUserHighlights;

        if (highlights.isEmpty) {
          return AppEmptyState(
            icon: Icons.bookmark_border_rounded,
            title: l10n.noSavedVerses,
            message: l10n.saveVersesByHighlighting,
          );
        }

        return _buildHighlightsList(context, highlights);
      }),
    );
  }

  Widget _buildHighlightsList(
      BuildContext context, List<BibleHighlight> highlights) {
    // Group highlights by book
    final groupedHighlights = <String, List<BibleHighlight>>{};
    for (final highlight in highlights) {
      if (!groupedHighlights.containsKey(highlight.bookName)) {
        groupedHighlights[highlight.bookName] = [];
      }
      groupedHighlights[highlight.bookName]!.add(highlight);
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppScale.space24),
      itemCount: groupedHighlights.length,
      itemBuilder: (context, index) {
        final bookName = groupedHighlights.keys.elementAt(index);
        final bookHighlights = groupedHighlights[bookName]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppGroupHead(title: bookName, count: bookHighlights.length),
            for (final highlight in bookHighlights)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppScale.gutter, 0, AppScale.gutter, AppScale.space8),
                child: _buildHighlightItem(context, highlight),
              ),
          ],
        );
      },
    );
  }

  Widget _buildHighlightItem(BuildContext context, BibleHighlight highlight) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final String reference = '${highlight.bookName} ${highlight.chapter}:'
        '${highlight.startVerse}'
        '${highlight.endVerse != highlight.startVerse ? '-${highlight.endVerse}' : ''}';

    return Container(
      decoration: BoxDecoration(
        color: s.paper2,
        borderRadius: BorderRadius.circular(AppScale.radiusRow),
        border: Border.all(color: s.rule, width: AppScale.ruleHair),
      ),
      child: InkWell(
        onTap: () => _navigateToHighlight(context, highlight),
        borderRadius: BorderRadius.circular(AppScale.radiusRow),
        child: Padding(
          padding: const EdgeInsets.all(AppScale.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // The reader's own highlighter colour: data, not palette.
                  Container(
                    width: AppScale.space12,
                    height: AppScale.space12,
                    decoration: BoxDecoration(
                      color: _getColorFromString(highlight.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppScale.space8),
                  Expanded(
                    child: Text(
                      reference,
                      style: type.labelLarge?.copyWith(color: s.accent),
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.delete_outline_rounded,
                    iconSize: AppScale.iconMd,
                    onPressed: () => _showDeleteDialog(context, highlight),
                  ),
                ],
              ),
              const SizedBox(height: AppScale.space8),
              FutureBuilder<String>(
                future: _getVerseText(highlight),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Text(
                      AppLocalizations.of(context).loading,
                      style: type.bodySmall,
                    );
                  }

                  return Text(
                    snapshot.data ?? '',
                    style: type.bodyMedium?.copyWith(color: s.ink2),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getColorFromString(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'yellow':
        return Colors.yellow;
      case 'orange':
        return Colors.orange;
      case 'green':
        return Colors.green;
      case 'blue':
        return Colors.blue;
      case 'red':
        return Colors.red;
      case 'purple':
        return Colors.purple;
      default:
        return Colors.yellow;
    }
  }

  Future<String> _getVerseText(BibleHighlight highlight) async {
    try {
      final book = bibleController.bookController.getBook(highlight.bookName);
      if (book != null && book.chapterData.containsKey(highlight.chapter)) {
        final chapterData = book.chapterData[highlight.chapter]!;
        final verses = chapterData.verses;

        if (highlight.startVerse == highlight.endVerse) {
          return verses[highlight.startVerse] ?? '';
        } else {
          final verseTexts = <String>[];
          for (int i = highlight.startVerse; i <= highlight.endVerse; i++) {
            if (verses.containsKey(i)) {
              verseTexts.add('$i. ${verses[i]}');
            }
          }
          return verseTexts.join('\n\n');
        }
      }
    } catch (e) {
      // An unreadable chapter simply shows no verse text.
    }
    return '';
  }

  void _navigateToHighlight(BuildContext context, BibleHighlight highlight) {
    bibleController.navigateToVerse(
      highlight.bookName,
      highlight.chapter,
      highlight.startVerse,
    );

    // Close the highlights page
    Navigator.of(context).pop();
  }

  void _showDeleteDialog(BuildContext context, BibleHighlight highlight) {
    final l10n = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteHighlight),
        content: Text(l10n.confirmDeleteHighlight),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () {
              highlightController.removeHighlight(highlight.id);
              Navigator.of(context).pop();
            },
            child: Text(
              l10n.delete,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}
