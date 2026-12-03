import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/backup_provider.dart';
import '../providers/auth_provider.dart';
import '../../information/providers/information_provider.dart';
import '../../../core/utils/app_scaffold_messenger.dart';
import '../../../core/widgets/confirmation_dialog.dart';

class BackupCard extends StatelessWidget {
  const BackupCard({super.key});

  Future<void> _handleCreateBackup(
    BuildContext context,
    BackupProvider backup,
  ) async {
    if (backup.backupExists) {
      final proceed = await showConfirmationDialog(
        context: context,
        title: 'Create new backup?',
        bodyText:
            'Do you want to create a new backup? This will overwrite any previous backup data.',
      );

      if (!proceed) return;
    }

    final retCode = await backup.uploadBackup();

    late String msg;

    switch (retCode) {
      case null:
        msg = 'Backup created successfully!';
        break;
      case 'not-authorized':
        msg = 'Google drive permissions are required to create the backup.';
        break;
      case 'authorization-expired':
        msg =
            "Token's expired. You will have to authorize the app again to access Google Drive.";
        break;
      case 'network-error':
        msg = 'Failed to create backup. Please check your internet connection.';
        break;
      default:
        msg = 'Unexpected error occured. Failed to create backup.';
    }

    AppScaffoldMessenger.showMessage(msg);
  }

  Future<void> _handleLoadLastCreatedDate(BackupProvider backup) async {
    final retCode = await backup.loadLastBackupCreatedDate();

    late String msg;

    switch (retCode) {
      case 'not-authorized':
        msg = 'Google drive permissions are required to create the backup.';
        break;
      case 'authorization-expired':
        msg =
            "Token's expired. You will have to authorize the app again to access Google Drive.";
        break;
      case 'network-error':
        msg = 'Please check your internet connection.';
        break;
      default:
        msg =
            'An unexpected error occured. Failed to refresh last backup created date.';
    }

    if (retCode != null) {
      AppScaffoldMessenger.showMessage(msg);
    }
  }

  Future<void> _handleAuthorization(BackupProvider backup) async {
    final retCode = await backup.ensureAuthorized();

    if (retCode == null) {
      AppScaffoldMessenger.showMessage(
        'Google Drive authorized successfully!',
      );
      return;
    }

    late String msg;

    switch (retCode) {
      case 'process-interrupted':
        msg = 'Authorization was cancelled or interrupted.';
        break;
      case 'network-error':
        msg = 'Please check your internet connection and try again.';
        break;
      case 'authorization-expired':
        msg = 'Google Drive authorization expired. Please try again.';
        break;
      default:
        msg = 'An unexpected error occurred during authorization.';
    }

    AppScaffoldMessenger.showMessage(msg);
  }

  Future<BackupRestoreStrategy?> _showStrategySelectionDialog(
    BuildContext context,
  ) {
    return showDialog<BackupRestoreStrategy>(
      context: context,
      builder: (ctx) {
        var selectedStrategy = BackupRestoreStrategy.merge;
        final textTheme = Theme.of(ctx).textTheme;

        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text('Restore backup'),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              content: RadioGroup(
                onChanged: (value) {
                  setState(() => selectedStrategy = value!);
                },
                groupValue: selectedStrategy,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile(
                      title: const Text(
                        'Merge',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'Add backup data while preserving existing data.',
                        style: textTheme.bodySmall,
                      ),
                      value: BackupRestoreStrategy.merge,
                    ),
                    RadioListTile(
                      title: const Text(
                        'Replace',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'Replace all current data with backup data.',
                        style: textTheme.bodySmall,
                      ),
                      value: BackupRestoreStrategy.replace,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, selectedStrategy),
                  child: const Text('Restore'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _handleRestoreBackup(
    BuildContext context,
    BackupProvider backup,
  ) async {
    final strategy = await _showStrategySelectionDialog(context);
    if (strategy == null || !context.mounted) return;

    if (strategy == BackupRestoreStrategy.replace) {
      final ok = await showConfirmationDialog(
        context: context,
        bodyText:
            'It will replace your current data with the backup data.\n'
            'This action cannot be undone.',
        confirmText: 'Proceed',
      );

      if (!ok || !context.mounted) return;
    }

    final retCode = await backup.restoreBackup(
      strategy: strategy,
      infoProvider: context.read<InformationProvider>(),
    );

    late String msg;

    switch (retCode) {
      case null:
        msg = 'Backup restored successfully!';
        break;
      case 'no-backup-exists':
        msg = 'Cannot restore backup because no backup exists.';
        break;
      case 'corrupt-backup':
        msg = 'Cannot restore backup because the backup file is corrupted.';
        break;
      case 'restore-failed':
        msg = 'Failed to restore backup because of database related issue.';
        break;
      case 'network-error':
        msg =
            'Failed to restore backup. Please check your internet connection and try again.';
        break;
      case 'authorization-expired':
        msg = 'Google Drive authorization expired. Please try again.';
        break;
      default:
        msg = 'An unexpected error occurred while restoring backup.';
    }

    AppScaffoldMessenger.showMessage(msg);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    final backup = context.watch<BackupProvider>();
    final isLoggedIn = context.select<AuthProvider, bool>((p) => p.isLoggedIn);
    final lastBackupTxt = backup.isLoadingLastCreatedDate
        ? 'Loading...'
        : backup.lastCreatedDate;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Backup',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Keep your information safe by creating a backup '
              'on your Google Drive.',
            ),
            const SizedBox(height: 20),
            if (isLoggedIn) ...[
              if (!backup.isAuthorized) ...[
                Row(
                  children: [
                    const Icon(Icons.info_outline),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Authorize Google Drive to create and manage your backups.',
                        style: textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: backup.isAuthorizationInProcess
                        ? null
                        : () => _handleAuthorization(backup),
                    icon: backup.isAuthorizationInProcess
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 1.5),
                          )
                        : const Icon(Icons.cloud_outlined),
                    label: Text(
                      backup.isAuthorizationInProcess
                          ? 'Authorizing...'
                          : 'Authorize Google Drive',
                    ),
                  ),
                ),
              ] else ...[
                Row(
                  children: [
                    const Icon(Icons.cloud_upload_outlined),
                    const SizedBox(width: 8),
                    Text(
                      'Last backup: $lastBackupTxt',
                      style: textTheme.bodySmall,
                    ),
                    if (backup.allowReloadLastCreatedDate)
                      SizedBox.square(
                        dimension: 20,
                        child: IconButton(
                          onPressed: () => _handleLoadLastCreatedDate(backup),
                          visualDensity: VisualDensity(
                            horizontal: VisualDensity.minimumDensity,
                            vertical: VisualDensity.minimumDensity,
                          ),
                          highlightColor: Colors.transparent,
                          icon: const Icon(
                            Icons.refresh_outlined,
                            size: 18,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: backup.isUploadingBackup
                      ? FilledButton.icon(
                          onPressed: null,
                          icon: const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 1.5),
                          ),
                          label: const Text('Uploading...'),
                        )
                      : FilledButton.icon(
                          onPressed: () => _handleCreateBackup(context, backup),
                          icon: const Icon(Icons.cloud_upload_outlined),
                          label: const Text('Create backup'),
                        ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.cloud_download_outlined),
                    const SizedBox(width: 8),
                    Text(
                      'Last restored: ${backup.lastRestoredDate}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: backup.isRestoringBackup
                      ? OutlinedButton.icon(
                          onPressed: null,
                          icon: const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 1.5),
                          ),
                          label: const Text('Restoring...'),
                        )
                      : OutlinedButton.icon(
                          onPressed: backup.backupExists
                              ? () => _handleRestoreBackup(context, backup)
                              : null,
                          icon: const Icon(Icons.cloud_download_outlined),
                          label: const Text('Restore backup'),
                        ),
                ),
              ],
            ] else ...[
              Row(
                children: [
                  const Icon(Icons.info_outline),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sign in to your Google account above to create backups.',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
