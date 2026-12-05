import 'package:flutter/material.dart';
import 'package:fihirana/core/utils/version_check_service.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/l10n/app_localizations.dart';

class UpdateDialog extends StatefulWidget {
  final bool updateAvailable;

  const UpdateDialog({super.key, required this.updateAvailable});

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _isDownloading = false;
  bool _downloadCompleted = false;

  Future<void> _startFlexibleUpdate() async {
    setState(() {
      _isDownloading = true;
    });

    try {
      await VersionCheckService.triggerFlexibleUpdate();

      if (mounted) {
        setState(() {
          _isDownloading = false;
          _downloadCompleted = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });

        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.errorDownloadingUpdate2),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _completeFlexibleUpdate() async {
    try {
      await VersionCheckService.completeFlexibleUpdate();
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.errorInstallingUpdate),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _performImmediateUpdate() async {
    try {
      await VersionCheckService.triggerImmediateUpdate();
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.errorCheckingUpdates),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.updateAvailableTitle),
      content: Text(l10n.updateAvailableContent),
      actions: [
        AppButton(
          label: l10n.no,
          tone: AppButtonTone.plain,
          size: AppButtonSize.small,
          onPressed: () => Navigator.of(context).pop(),
        ),
        if (!_downloadCompleted && !_isDownloading) ...[
          AppButton(
            label: l10n.download,
            tone: AppButtonTone.gray,
            size: AppButtonSize.small,
            onPressed: _startFlexibleUpdate,
          ),
          AppButton(
            label: l10n.updateNow,
            tone: AppButtonTone.filled,
            size: AppButtonSize.small,
            onPressed: _performImmediateUpdate,
          ),
        ],
        if (_isDownloading) ...[
          AppButton(
            label: l10n.downloading3,
            tone: AppButtonTone.gray,
            size: AppButtonSize.small,
            isLoading: true,
            onPressed: null,
          ),
        ],
        if (_downloadCompleted) ...[
          AppButton(
            label: l10n.install,
            tone: AppButtonTone.filled,
            size: AppButtonSize.small,
            onPressed: _completeFlexibleUpdate,
          ),
        ],
      ],
    );
  }
}
