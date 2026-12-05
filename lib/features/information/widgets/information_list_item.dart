import 'package:flutter/material.dart';

import '../models/information.dart';
import '../screens/information_detail_screen.dart';
import '../../../core/utils/date_formatter.dart';

class InformationListItem extends StatelessWidget {
  final Information information;

  const InformationListItem({
    super.key,
    required this.information,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return InkWell(
      onTap: () => Navigator.of(context).pushNamed(
        InformationDetailScreen.routeName,
        arguments: information.id,
      ),
      borderRadius: const BorderRadius.all(Radius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          children: [
            Icon(information.type.icon),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          information.title,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (information.isClaim) ...[
                        const SizedBox(width: 4),
                        Card(
                          color: information.claimStatus!.getBackgroundColor(
                            brightness,
                          ),
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Icon(
                              information.claimStatus!.icon,
                              color: information.claimStatus!
                                  .getForegroundColor(brightness),
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${information.type.displayName} • ${DateFormatter.formatAsDuration(information.createdAt)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withAlpha(178),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
