import 'package:flutter/material.dart';

import '../widgets/auth_card.dart';
import '../../../core/widgets/custom_sliver_app_bar.dart';

class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: 12)),
          CustomSliverAppBar(
            title: 'Backup',
            subtitle: 'Keep your knowledge in sync across devices.',
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: 12),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: AuthCard(),
            ),
          ),
        ],
      ),
    );
  }
}
