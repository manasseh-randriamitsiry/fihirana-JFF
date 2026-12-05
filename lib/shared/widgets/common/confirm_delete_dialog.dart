import 'package:flutter/material.dart';
import 'package:fihirana/app/theme/color_controller.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'localization_extension.dart';

class ConfirmDeleteDialog extends StatelessWidget {
  final ColorController colorController;
  final String title;
  final String content;
  final VoidCallback onConfirm;
  final String? confirmText;
  final String? cancelText;

  const ConfirmDeleteDialog({
    super.key,
    required this.colorController,
    required this.title,
    required this.content,
    required this.onConfirm,
    this.confirmText,
    this.cancelText,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: colorController.backgroundColor.value,
      title: Text(
        title,
        style: TextStyle(color: colorController.textColor.value),
      ),
      content: Text(
        content,
        style: TextStyle(color: colorController.textColor.value),
      ),
      actions: [
        AppButton(
          label: cancelText ?? context.translate((l) => l.cancel),
          tone: AppButtonTone.plain,
          size: AppButtonSize.small,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(
          label: confirmText ?? context.translate((l) => l.delete),
          tone: AppButtonTone.destructive,
          size: AppButtonSize.small,
          onPressed: () {
            Navigator.pop(context);
            onConfirm();
          },
        ),
      ],
    );
  }

  static Future<void> show({
    required BuildContext context,
    required ColorController colorController,
    required String title,
    required String content,
    required VoidCallback onConfirm,
    String? confirmText,
    String? cancelText,
  }) {
    return showDialog(
      context: context,
      builder: (context) => ConfirmDeleteDialog(
        colorController: colorController,
        title: title,
        content: content,
        onConfirm: onConfirm,
        confirmText: confirmText,
        cancelText: cancelText,
      ),
    );
  }
}
