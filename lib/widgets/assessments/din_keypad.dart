import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/widgets/assessments/listening_layout.dart';

/// A triplet is text so that repeated digits and leading zeroes are preserved.
class DinKeypad extends StatelessWidget {
  const DinKeypad({
    super.key,
    this.boxesKey,
    required this.digits,
    required this.enabled,
    required this.onChanged,
  }) : assert(digits.length <= 3);

  final String digits;
  final Key? boxesKey;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final compact = ListeningLayout.of(context).compact;
    final keySize = Size(0, compact ? 48 : 52);
    final canType = enabled && digits.length < 3;
    final canEdit = enabled && digits.isNotEmpty;

    Widget number(int digit) => Expanded(
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.surfaceContainerLow,
          foregroundColor: scheme.onSurface,
          disabledBackgroundColor: scheme.surfaceContainerLow,
          padding: const EdgeInsets.symmetric(vertical: 8),
          minimumSize: keySize,
          textStyle: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: canType ? () => onChanged('$digits$digit') : null,
        child: Text('$digit'),
      ),
    );

    return Column(
      children: [
        Semantics(
          key: boxesKey,
          liveRegion: true,
          label: 'Your answer',
          value: digits.isEmpty ? 'Empty' : digits.split('').join(', '),
          excludeSemantics: true,
          child: Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: _DigitBox(
                    digit: i < digits.length ? digits[i] : null,
                    active: canType && digits.length == i,
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: compact ? 6 : 16),
        for (var first = 1; first <= 7; first += 3) ...[
          Row(
            children: [
              number(first),
              const SizedBox(width: 10),
              number(first + 1),
              const SizedBox(width: 10),
              number(first + 2),
            ],
          ),
          SizedBox(height: compact ? 4 : 8),
        ],
        Row(
          children: [
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.onPrimaryContainer,
                  padding: EdgeInsets.zero,
                  minimumSize: keySize,
                ),
                onPressed: canEdit ? () => onChanged('') : null,
                child: const Text('Clear'),
              ),
            ),
            const SizedBox(width: 10),
            number(0),
            const SizedBox(width: 10),
            Expanded(
              child: IconButton(
                tooltip: 'Delete last digit',
                color: scheme.onPrimaryContainer,
                style: IconButton.styleFrom(minimumSize: keySize),
                onPressed: canEdit
                    ? () => onChanged(digits.substring(0, digits.length - 1))
                    : null,
                icon: const Icon(Icons.backspace_outlined),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DigitBox extends StatelessWidget {
  const _DigitBox({required this.digit, required this.active});

  final String? digit;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      constraints: BoxConstraints(
        minHeight: ListeningLayout.of(context).compact ? 48 : 64,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: digit == null
            ? scheme.surfaceContainerLowest
            : scheme.primaryContainer,
        border: Border.all(
          color: active ? scheme.primary : scheme.outlineVariant,
          width: active ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: digit == null
          ? Container(
              width: 20,
              height: 3,
              decoration: BoxDecoration(
                color: active ? scheme.primary : scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            )
          : Text(
              digit!,
              style: theme.textTheme.headlineLarge?.copyWith(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }
}
