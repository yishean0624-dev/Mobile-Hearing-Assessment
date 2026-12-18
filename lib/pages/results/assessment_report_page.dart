import 'package:mobile_hearing_app/logic/assessment_shared/frequencies.dart';
import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/utils/app_translations.dart';
import 'package:mobile_hearing_app/core/utils/record_time.dart';
import 'package:mobile_hearing_app/widgets/results/audiogram_painter.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class ClinicalAudiogramScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  const ClinicalAudiogramScreen({super.key, required this.data});

  @override
  State<ClinicalAudiogramScreen> createState() =>
      _ClinicalAudiogramScreenState();
}

class _ClinicalAudiogramScreenState extends State<ClinicalAudiogramScreen> {
  final GlobalKey _chartKey = GlobalKey();
  int? _selectedFreq;

  void _selectFrequencyAtDx(double dx) {
    final renderBox =
        _chartKey.currentContext?.findRenderObject() as RenderBox?;
    final chartWidth = renderBox?.size.width ?? 0;
    if (chartWidth <= 0) return;
    const freqs = assessmentFrequencies;
    final ratio = (dx / chartWidth).clamp(0.0, 1.0);
    final idx = (ratio * (freqs.length - 1)).round().clamp(0, freqs.length - 1);
    final freq = freqs[idx];
    if (_selectedFreq != freq) {
      setState(() => _selectedFreq = freq);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final isDark = theme.brightness == Brightness.dark;

    final Map<String, dynamic> leftEarData = widget.data['left'] ?? {};
    final Map<String, dynamic> rightEarData = widget.data['right'] ?? {};
    final Map<String, dynamic> nbLeftData = widget.data['nb_left'] ?? {};
    final Map<String, dynamic> nbRightData = widget.data['nb_right'] ?? {};

    const reportFrequencies = assessmentFrequencies;
    int measured(Map<String, dynamic> values) =>
        reportFrequencies.where((hz) => values['$hz'] is num).length;
    final masking = widget.data['standardMaskingEnabled'];

    final bool isFsTest = widget.data['type'] == 'fs_test';
    final leftColor = isDark
        ? const Color(0xFF74C0FC)
        : const Color(0xFF2B6CB0);
    final rightColor = isDark
        ? const Color(0xFFFF7A7A)
        : const Color(0xFFD64545);
    final modeColor = isFsTest ? palette.fsMode : palette.standardMode;
    final modeGradient = isFsTest
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.fsMode,
              Color.lerp(palette.fsMode, const Color(0xFF9D6FF3), 0.5)!,
            ],
          )
        : palette.brandGradient;

    final completedLabel = widget.data['completedAt'] != null
        ? 'Completed: ${recordTime(widget.data['completedAt'])}'
        : (widget.data['date']?.toString().trim().isNotEmpty ?? false)
        ? 'Completed: ${widget.data['date']}'
        : null;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 64,
        leading: CircleBackButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        ),
        title: Text(
          isFsTest ? 'FS Battery Report' : t('audiometry_report'),
          style: TextStyle(
            color: scheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.data['simulation'] == true) ...[
                    const SimulationBanner(
                      message:
                          'Simulation — example data. Not saved to history.',
                    ),
                    const SizedBox(height: 16),
                  ],

                  SectionHeader(title: 'AUDIOGRAM', accentColor: modeColor),
                  const SizedBox(height: 12),

                  AccentCard(
                    accentGradient: modeGradient,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          isFsTest
                              ? 'Frequency Selectivity Audiogram'
                              : 'Audiogram Chart',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            _EarLegendChip(
                              icon: Icons.close_rounded,
                              color: leftColor,
                              label: t('left_ear'),
                            ),
                            _EarLegendChip(
                              icon: Icons.circle_outlined,
                              color: rightColor,
                              label: t('right_ear'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 28,
                            bottom: 24,
                            right: 10,
                            top: 8,
                          ),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapDown: (d) =>
                                _selectFrequencyAtDx(d.localPosition.dx),
                            onHorizontalDragStart: (d) =>
                                _selectFrequencyAtDx(d.localPosition.dx),
                            onHorizontalDragUpdate: (d) =>
                                _selectFrequencyAtDx(d.localPosition.dx),
                            child: SizedBox(
                              key: _chartKey,
                              height: 256,
                              width: double.infinity,
                              child: CustomPaint(
                                painter: AudiogramPainter(
                                  leftEarData,
                                  rightEarData,
                                  nbLeftData,
                                  nbRightData,
                                  scheme.outlineVariant.withValues(alpha: 0.75),
                                  scheme.onSurfaceVariant,
                                  leftColor,
                                  rightColor,
                                  scheme.surfaceContainerLowest,
                                  _selectedFreq?.toString(),
                                  modeColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Horizontal: Frequency (Hz) · Vertical: Relative level (0–100)',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (_selectedFreq case final frequency?) ...[
                          const SizedBox(height: 12),
                          _FrequencyDetailPanel(
                            selectedFreq: frequency,
                            isFsTest: isFsTest,
                            leftData: leftEarData,
                            rightData: rightEarData,
                            nbLeftData: nbLeftData,
                            nbRightData: nbRightData,
                            leftColor: leftColor,
                            rightColor: rightColor,
                            accentColor: modeColor,
                            onClear: () => setState(() => _selectedFreq = null),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  SectionHeader(
                    title: isFsTest
                        ? 'FREQUENCY SELECTIVITY'
                        : 'THRESHOLD BREAKDOWN',
                    accentColor: modeColor,
                  ),
                  const SizedBox(height: 12),

                  if (isFsTest)
                    _buildFSCard(
                      context,
                      nbLeftData,
                      nbRightData,
                      leftEarData,
                      rightEarData,
                      reportFrequencies,
                      leftColor,
                      rightColor,
                      modeColor,
                    )
                  else
                    _buildStandardTableCard(
                      context,
                      leftEarData,
                      rightEarData,
                      reportFrequencies,
                      leftColor,
                      rightColor,
                      modeColor,
                    ),

                  if (!isFsTest) ...[
                    const SizedBox(height: 16),
                    Material(
                      color: scheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(20),
                      child: ExpansionTile(
                        title: const Text('Assessment details'),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          16,
                        ),
                        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Frequencies tested per ear (out of ${reportFrequencies.length})',
                          ),
                          Text(
                            'Left ${measured(leftEarData)} · Right ${measured(rightEarData)}',
                          ),
                          const SizedBox(height: 10),
                          Text(
                            masking == true
                                ? 'Masking enabled'
                                : masking == false
                                ? 'Masking disabled'
                                : 'Masking setting unavailable',
                          ),
                          if (masking == true)
                            const Text(
                              'This setting allows noise during eligible tones. The record does not say when noise played.',
                            ),
                          const SizedBox(height: 10),
                          const Text(
                            'Relative levels use a 0–100 app scale. They do not measure dB HL.',
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (completedLabel != null) ...[
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            completedLabel,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFSCard(
    BuildContext context,
    Map<String, dynamic> nbL,
    Map<String, dynamic> nbR,
    Map<String, dynamic> notchL,
    Map<String, dynamic> notchR,
    List<int> reportFrequencies,
    Color leftColor,
    Color rightColor,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return AccentCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: palette.fsModeContainer,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.analytics_rounded,
                  color: palette.fsMode,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Frequency Selectivity (FS) Score',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: palette.fsModeContainer.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Freq (Hz)',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: palette.onFsModeContainer,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Left FS',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: leftColor,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Right FS',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: rightColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          ...List.generate(reportFrequencies.length, (index) {
            final freq = reportFrequencies[index];
            final fStr = freq.toString();
            String leftFsStr = 'Not tested';
            if (notchL.containsKey(fStr) && nbL.containsKey(fStr)) {
              final int nDb = ((nbL[fStr] as num) * 100).round();
              final int notchDb = ((notchL[fStr] as num) * 100).round();
              final int diff = nDb - notchDb;
              final int roundedDiff = (diff / 5).round() * 5;
              leftFsStr = '$roundedDiff';
            }
            String rightFsStr = 'Not tested';
            if (notchR.containsKey(fStr) && nbR.containsKey(fStr)) {
              final int nDb = ((nbR[fStr] as num) * 100).round();
              final int notchDb = ((notchR[fStr] as num) * 100).round();
              final int diff = nDb - notchDb;
              final int roundedDiff = (diff / 5).round() * 5;
              rightFsStr = '$roundedDiff';
            }

            return _FrequencyRow(
              freqLabel: '$freq',
              leftValue: leftFsStr,
              rightValue: rightFsStr,
              leftColor: leftColor,
              rightColor: rightColor,
              accentColor: accentColor,
              striped: index.isOdd,
              selected: _selectedFreq == freq,
              onTap: () => setState(
                () => _selectedFreq = _selectedFreq == freq ? null : freq,
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStandardTableCard(
    BuildContext context,
    Map<String, dynamic> left,
    Map<String, dynamic> right,
    List<int> reportFrequencies,
    Color leftColor,
    Color rightColor,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return AccentCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: palette.standardModeContainer,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.table_rows_rounded,
                  color: palette.standardMode,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Frequency Breakdown',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Freq (Hz)',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Left (relative)',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: leftColor,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Right (relative)',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: rightColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          ...List.generate(reportFrequencies.length, (index) {
            final freq = reportFrequencies[index];
            final fStr = freq.toString();
            // Legacy relative software scale; no calibrated dB HL conversion.
            final lStr = left[fStr] is num
                ? '${((left[fStr] as num) * 100).toInt()} rel.'
                : 'Not tested';
            final rStr = right[fStr] is num
                ? '${((right[fStr] as num) * 100).toInt()} rel.'
                : 'Not tested';

            return _FrequencyRow(
              freqLabel: '$freq',
              leftValue: lStr,
              rightValue: rStr,
              leftColor: leftColor,
              rightColor: rightColor,
              accentColor: accentColor,
              striped: index.isOdd,
              selected: _selectedFreq == freq,
              onTap: () => setState(
                () => _selectedFreq = _selectedFreq == freq ? null : freq,
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _FrequencyDetailPanel extends StatelessWidget {
  const _FrequencyDetailPanel({
    required this.selectedFreq,
    required this.isFsTest,
    required this.leftData,
    required this.rightData,
    required this.nbLeftData,
    required this.nbRightData,
    required this.leftColor,
    required this.rightColor,
    required this.accentColor,
    required this.onClear,
  });

  final int selectedFreq;
  final bool isFsTest;
  final Map<String, dynamic> leftData;
  final Map<String, dynamic> rightData;
  final Map<String, dynamic> nbLeftData;
  final Map<String, dynamic> nbRightData;
  final Color leftColor;
  final Color rightColor;
  final Color accentColor;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final key = selectedFreq.toString();
    final leftRaw = leftData[key];
    final rightRaw = rightData[key];
    final leftVal = leftRaw is num ? (leftRaw * 100).toInt() : null;
    final rightVal = rightRaw is num ? (rightRaw * 100).toInt() : null;

    String? detailNote;
    if (isFsTest) {
      final nbL = nbLeftData[key];
      final nbR = nbRightData[key];
      if (nbL is num && nbR is num) {
        detailNote =
            'Baseline NB · Left ${(nbL * 100).round()} / Right ${(nbR * 100).round()}';
      }
    } else if (leftVal != null && rightVal != null) {
      final diff = (leftVal - rightVal).abs();
      detailNote = diff == 0
          ? 'Both ears matched at this frequency'
          : 'Ear difference: $diff rel.';
    } else if (leftVal == null && rightVal == null) {
      detailNote = 'Not tested in this session';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StatusTag(
                label: '$selectedFreq Hz',
                bg: accentColor.withValues(alpha: 0.16),
                fg: accentColor,
                icon: Icons.graphic_eq_rounded,
              ),
              const Spacer(),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onClear,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _EarStatTile(
                  label: t('left_ear'),
                  value: leftVal != null ? '$leftVal rel.' : 'Not tested',
                  color: leftColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EarStatTile(
                  label: t('right_ear'),
                  value: rightVal != null ? '$rightVal rel.' : 'Not tested',
                  color: rightColor,
                ),
              ),
            ],
          ),
          if (detailNote != null) ...[
            const SizedBox(height: 8),
            Text(
              detailNote,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EarStatTile extends StatelessWidget {
  const _EarStatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _EarLegendChip extends StatelessWidget {
  const _EarLegendChip({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FrequencyRow extends StatelessWidget {
  const _FrequencyRow({
    required this.freqLabel,
    required this.leftValue,
    required this.rightValue,
    required this.leftColor,
    required this.rightColor,
    required this.accentColor,
    required this.striped,
    required this.selected,
    required this.onTap,
  });

  final String freqLabel;
  final String leftValue;
  final String rightValue;
  final Color leftColor;
  final Color rightColor;
  final Color accentColor;
  final bool striped;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected
                ? accentColor.withValues(alpha: 0.1)
                : striped
                ? scheme.surfaceContainerLow.withValues(alpha: 0.55)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: selected
                ? Border.all(color: accentColor.withValues(alpha: 0.35))
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  freqLabel,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: selected ? accentColor : scheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  leftValue,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: leftValue == 'Not tested'
                        ? scheme.onSurfaceVariant
                        : leftColor,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  rightValue,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: rightValue == 'Not tested'
                        ? scheme.onSurfaceVariant
                        : rightColor,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
