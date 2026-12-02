import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_assets.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../providers/auth_provider.dart';
import '../providers/backup_provider.dart';

class AuthCard extends StatelessWidget {
  const AuthCard({super.key});

  Future<void> _handleSignOut(BuildContext context, AuthProvider auth) async {
    final ok = await showConfirmationDialog(
      context: context,
      title: 'Sign out?',
      bodyText: 'Are you sure you want to sign out of your account?',
    );

    if (ok) {
      await auth.signOut();
    }
  }

  Future<void> _handleSignIn(BuildContext context, AuthProvider auth) async {
    final code = await auth.signIn();

    late String errorText;

    switch (code) {
      case AuthErrorCode.cancelled:
        errorText = 'Sign-in cancelled.';
        break;
      case AuthErrorCode.network:
        errorText = 'Please check your internet connection.';
        break;
      case AuthErrorCode.interrupted:
        errorText = 'Sign-in process interupted.';
        break;
      default:
        errorText = 'An unexpected error occured.';
    }

    if (code != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorText)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final isLoading = auth.isLoading;
    final isUploadingBackup = context.select<BackupProvider, bool>(
      (b) => b.isUploadingBackup,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 35,
              backgroundColor: Colors.transparent,
              child: ClipOval(
                child: user?.photoUrl != null
                    ? FadeInImage.assetNetwork(
                        placeholder: AppAssets.profileImg,
                        image: auth.user!.photoUrl!,
                        width: 70,
                        height: 70,
                        fit: BoxFit.cover,
                      )
                    : Image.asset(
                        AppAssets.profileImg,
                        width: 70,
                        height: 70,
                        fit: BoxFit.cover,
                      ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.displayName ?? 'Not signed in',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.email ?? 'Sign in to manage backups.',
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  if (isLoading)
                    OutlinedButton(
                      onPressed: null,
                      child: const Text('Loading...'),
                    )
                  else if (auth.isLoggedIn)
                    OutlinedButton.icon(
                      onPressed: isUploadingBackup
                          ? null
                          : () => _handleSignOut(context, auth),
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign out'),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: () => _handleSignIn(context, auth),
                      label: const Text('Sign in with Google'),
                      icon: Image.asset(
                        AppAssets.googleGImg,
                        width: 20,
                        height: 20,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
