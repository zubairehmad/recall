import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/date_formatter.dart';
import '../providers/backup_provider.dart';
import '../providers/auth_provider.dart';

class BackupCard extends StatelessWidget {
  const BackupCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    final backup = context.watch<BackupProvider>();
    final isLoggedIn = context.select<AuthProvider, bool>((p) => p.isLoggedIn);
    final lastBackupTxt = backup.isLoadingLastCreatedDate
        ? 'Loading...'
        : _formatDateTime(backup.lastCreatedDate);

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
              Row(
                children: [
                  const Icon(Icons.cloud_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Last backup: $lastBackupTxt',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
                        onPressed: () => backup.uploadBackup(),
                        icon: const Icon(Icons.cloud_upload_outlined),
                        label: const Text('Create backup'),
                      ),
              ),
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

  String _formatDateTime(DateTime? time) {
    if (time == null) return 'Never';
    return DateFormatter.formatDate(time);
  }
}
