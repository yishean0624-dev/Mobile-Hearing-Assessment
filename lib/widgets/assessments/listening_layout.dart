import 'package:flutter/material.dart';

/// Reserve space for responses and Stop before sizing the illustration.
class ListeningLayout {
  const ListeningLayout._(this.compact, this.emblem, this.titleSize);
  final bool compact;
  final double emblem;
  final double titleSize;

  factory ListeningLayout.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final height =
        size.height -
        MediaQuery.paddingOf(context).vertical -
        (scale - 1).clamp(0, 2) * 120;
    final compact = height < 690 || size.width < 350;
    return ListeningLayout._(
      compact,
      (height - (compact ? 475 : 570)).clamp(56.0, 168.0).toDouble(),
      (size.width / (18 * scale)).clamp(16.0, 22.0).toDouble(),
    );
  }

  double get gap => compact ? 6 : 12;
  EdgeInsets get cardPadding => EdgeInsets.all(compact ? 12 : 20);
  EdgeInsets get pagePadding => EdgeInsets.fromLTRB(
    compact ? 12 : 20,
    compact ? 4 : 8,
    compact ? 12 : 20,
    12,
  );
}

class OnePlayNotice extends StatelessWidget {
  const OnePlayNotice({super.key, this.din = false});
  final bool din;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          Icons.info_outline_rounded,
          color: theme.colorScheme.primary,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            din
                ? 'You can replay the practice digits. After you tap Start Test Preview, each set appears only once.'
                : 'You can replay the practice tone. After you tap Start Test, each tone plays only once.',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
