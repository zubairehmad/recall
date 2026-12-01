import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

class BackupCard extends StatelessWidget {
  const BackupCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    final isLoggedIn = context.select<AuthProvider, bool>((p) => p.isLoggedIn);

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
                      'Last backup: Never',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Create backup'),
                ),
              ),
            ] else ...[
              if (isLoggedIn) ...[
                Row(
                  children: [
                    const Icon(Icons.cloud_outlined),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Last backup: Never',
                        style: textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: null,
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
          ],
        ),
      ),
    );
  }
}
