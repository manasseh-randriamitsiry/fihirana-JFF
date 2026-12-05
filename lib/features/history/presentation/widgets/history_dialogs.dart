import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fihirana/app/theme/color_controller.dart';
import 'package:fihirana/features/history/di/history_di.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/l10n/app_localizations.dart';

class ClearHistoryDialogWidget extends StatelessWidget {
  const ClearHistoryDialogWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorController = Get.find<ColorController>();
    final historyController = HistoryDI.historyController;
    final textColor = colorController.textColor.value;
    final backgroundColor = colorController.backgroundColor.value;

    return AlertDialog(
      backgroundColor: backgroundColor,
      title: Text(l10n.clearAllHistoryQuestion,
          style: TextStyle(color: textColor)),
      content:
          Text(l10n.historyCannotBeUndone, style: TextStyle(color: textColor)),
      actions: [
        AppButton(
          label: l10n.no,
          tone: AppButtonTone.plain,
          size: AppButtonSize.small,
          onPressed: () => Get.back(),
        ),
        AppButton(
          label: l10n.yes,
          tone: AppButtonTone.destructive,
          size: AppButtonSize.small,
          onPressed: () {
            historyController.clearHistory();
            Get.back();
          },
        ),
      ],
    );
  }
}

class DeleteSelectedHistoryDialogWidget extends StatelessWidget {
  const DeleteSelectedHistoryDialogWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorController = Get.find<ColorController>();
    final historyController = HistoryDI.historyController;
    final textColor = colorController.textColor.value;
    final backgroundColor = colorController.backgroundColor.value;

    return AlertDialog(
      backgroundColor: backgroundColor,
      title: Text(l10n.deleteSelectedHistoryQuestion,
          style: TextStyle(color: textColor)),
      content:
          Text(l10n.historyCannotBeUndone, style: TextStyle(color: textColor)),
      actions: [
        AppButton(
          label: l10n.no,
          tone: AppButtonTone.plain,
          size: AppButtonSize.small,
          onPressed: () => Get.back(),
        ),
        AppButton(
          label: l10n.yes,
          tone: AppButtonTone.destructive,
          size: AppButtonSize.small,
          onPressed: () {
            historyController.deleteSelectedItems();
            Get.back();
          },
        ),
      ],
    );
  }
}
