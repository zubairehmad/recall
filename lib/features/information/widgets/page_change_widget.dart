import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/information_provider.dart';

class PageChangeWidget extends StatefulWidget {
  const PageChangeWidget({super.key});

  @override
  State<PageChangeWidget> createState() => _PageChangeWidgetState();
}

class _PageChangeWidgetState extends State<PageChangeWidget> {
  bool _isLoading = false;

  Future<void> _changePage(bool goNext) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final infoProvider = context.read<InformationProvider>();
      if (goNext) {
        await infoProvider.goNextPage();
      } else {
        await infoProvider.goPrevPage();
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = context.select<InformationProvider, (int, bool)>(
      (p) => (p.pageNo, p.canGoNextPage),
    );

    final pageNo = res.$1;
    final canGoNext = res.$2;

    if (pageNo == 1 && !canGoNext) {
      return const SizedBox.shrink();
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 2),
        IconButton(
          onPressed: pageNo > 1 ? () => _changePage(false) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        const Spacer(),
        Text(pageNo.toString()),
        const Spacer(),
        IconButton(
          onPressed: canGoNext ? () => _changePage(true) : null,
          icon: const Icon(Icons.chevron_right),
        ),
        const Spacer(flex: 2),
      ],
    );
  }
}
