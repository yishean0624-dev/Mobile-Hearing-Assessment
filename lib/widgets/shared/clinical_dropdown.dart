import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';

/// Optional pinned action at the top of the picker sheet
/// (e.g. "Create new participant" or "All participants").
class DropdownPinnedAction {
  const DropdownPinnedAction({
    required this.title,
    this.subtitle,
    this.icon = Icons.add_rounded,
    this.isSelected = false,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final bool isSelected;
}

/// Reusable, theme-matched dropdown supporting both searchable lists
/// (`enableSearch: true`) and compact standard lists (`enableSearch: false`).
class ClinicalDropdown<T> extends StatelessWidget {
  const ClinicalDropdown({
    super.key,
    required this.items,
    required this.selected,
    required this.titleBuilder,
    required this.onChanged,
    this.enableSearch = true,
    this.labelText,
    this.subtitleBuilder,
    this.leadingBuilder,
    this.searchTokensBuilder,
    this.itemEquals,
    this.placeholderTitle = 'Select an option',
    this.placeholderSubtitle,
    this.placeholderIcon = Icons.list_rounded,
    this.sheetTitle = 'Select Option',
    this.searchHint = 'Search...',
    this.itemsHeader,
    this.emptyMessage,
    this.pinnedAction,
    this.onPinnedActionTap,
    this.allowClear = false,
    this.clearTooltip = 'Clear selection',
    this.enabled = true,
    this.hasError = false,
    this.showLeadingIcon = true,
  });

  final List<T> items;
  final T? selected;
  final String Function(T item) titleBuilder;
  final ValueChanged<T?> onChanged;

  /// Toggles the search bar and tall scrollable sheet (`true`) vs.
  /// a compact auto-sized bottom sheet (`false`).
  final bool enableSearch;

  /// Optional small label shown above the value when a selection is active
  /// (useful inside forms so it matches [TextFormField] labels).
  final String? labelText;

  final String? Function(T item)? subtitleBuilder;
  final Widget Function(BuildContext context, T item, bool isSelected)?
  leadingBuilder;
  final String Function(T item)? searchTokensBuilder;
  final bool Function(T a, T b)? itemEquals;

  final String placeholderTitle;
  final String? placeholderSubtitle;
  final IconData placeholderIcon;
  final String sheetTitle;
  final String searchHint;
  final String? itemsHeader;
  final String? emptyMessage;

  final DropdownPinnedAction? pinnedAction;
  final VoidCallback? onPinnedActionTap;

  final bool allowClear;
  final String clearTooltip;
  final bool enabled;
  final bool hasError;
  final bool showLeadingIcon;

  bool _matches(T a, T b) => itemEquals != null ? itemEquals!(a, b) : a == b;

  Future<void> _openSheet(BuildContext context) async {
    if (!enabled) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ClinicalDropdownSheet<T>(
        items: items,
        selected: selected,
        titleBuilder: titleBuilder,
        subtitleBuilder: subtitleBuilder,
        leadingBuilder: leadingBuilder,
        searchTokensBuilder: searchTokensBuilder,
        itemEquals: _matches,
        sheetTitle: sheetTitle,
        searchHint: searchHint,
        itemsHeader: itemsHeader,
        emptyMessage: emptyMessage,
        pinnedAction: pinnedAction,
        enableSearch: enableSearch,
        onSelectItem: (item) {
          Navigator.pop(context);
          onChanged(item);
        },
        onSelectPinned: () {
          Navigator.pop(context);
          if (onPinnedActionTap != null) {
            onPinnedActionTap!();
          } else {
            onChanged(null);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final hasValue = selected != null;
    final displayTitle = hasValue
        ? titleBuilder(selected as T)
        : placeholderTitle;
    final displaySubtitle = hasValue
        ? subtitleBuilder?.call(selected as T)
        : placeholderSubtitle;

    final borderColor = hasError
        ? scheme.error
        : hasValue
        ? scheme.primary.withValues(alpha: 0.6)
        : scheme.outlineVariant;

    final isCompactFormField =
        labelText != null && displaySubtitle == null && leadingBuilder == null;

    return Opacity(
      opacity: enabled ? 1.0 : 0.6,
      child: InkWell(
        onTap: enabled ? () => _openSheet(context) : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: isCompactFormField ? 10 : 12,
          ),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: hasError ? 1.5 : 1.0),
          ),
          child: Row(
            children: [
              if (showLeadingIcon) ...[
                if (hasValue && leadingBuilder != null)
                  leadingBuilder!(context, selected as T, true)
                else if (isCompactFormField)
                  Icon(
                    placeholderIcon,
                    size: 22,
                    color: hasValue ? scheme.primary : scheme.onSurfaceVariant,
                  )
                else
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: hasValue
                          ? clinical.standardModeContainer
                          : scheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      placeholderIcon,
                      size: 18,
                      color: hasValue
                          ? clinical.standardMode
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (labelText != null && hasValue) ...[
                      Text(
                        labelText!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: hasError ? scheme.error : scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 1),
                    ],
                    Text(
                      displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: isCompactFormField
                          ? theme.textTheme.bodyLarge?.copyWith(
                              color: hasValue
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                              fontWeight: hasValue
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            )
                          : theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                    ),
                    if (displaySubtitle != null &&
                        displaySubtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        displaySubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (hasValue && allowClear && enabled)
                IconButton(
                  tooltip: clearTooltip,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                  onPressed: () => onChanged(null),
                )
              else
                Icon(
                  enableSearch
                      ? Icons.unfold_more_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 22,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Form-validatable wrapper around [ClinicalDropdown].
class ClinicalDropdownFormField<T> extends FormField<T> {
  ClinicalDropdownFormField({
    super.key,
    required List<T> items,
    required T? value,
    required String Function(T item) titleBuilder,
    required ValueChanged<T?> onChanged,
    bool enableSearch = false,
    String? labelText,
    String? Function(T item)? subtitleBuilder,
    Widget Function(BuildContext context, T item, bool isSelected)?
    leadingBuilder,
    String Function(T item)? searchTokensBuilder,
    bool Function(T a, T b)? itemEquals,
    String placeholderTitle = 'Select an option',
    String? placeholderSubtitle,
    IconData placeholderIcon = Icons.list_rounded,
    String sheetTitle = 'Select Option',
    String searchHint = 'Search...',
    String? itemsHeader,
    String? emptyMessage,
    super.enabled = true,
    super.validator,
    super.autovalidateMode,
  }) : super(
         initialValue: value,
         builder: (field) {
           final theme = Theme.of(field.context);
           return Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             mainAxisSize: MainAxisSize.min,
             children: [
               ClinicalDropdown<T>(
                 items: items,
                 selected: value,
                 titleBuilder: titleBuilder,
                 subtitleBuilder: subtitleBuilder,
                 leadingBuilder: leadingBuilder,
                 searchTokensBuilder: searchTokensBuilder,
                 itemEquals: itemEquals,
                 enableSearch: enableSearch,
                 labelText: labelText,
                 placeholderTitle: placeholderTitle,
                 placeholderSubtitle: placeholderSubtitle,
                 placeholderIcon: placeholderIcon,
                 sheetTitle: sheetTitle,
                 searchHint: searchHint,
                 itemsHeader: itemsHeader,
                 emptyMessage: emptyMessage,
                 enabled: enabled,
                 hasError: field.hasError,
                 onChanged: (next) {
                   field.didChange(next);
                   onChanged(next);
                 },
               ),
               if (field.hasError) ...[
                 const SizedBox(height: 6),
                 Padding(
                   padding: const EdgeInsets.only(left: 12),
                   child: Text(
                     field.errorText!,
                     style: theme.textTheme.bodySmall?.copyWith(
                       color: theme.colorScheme.error,
                     ),
                   ),
                 ),
               ],
             ],
           );
         },
       );
}

class _ClinicalDropdownSheet<T> extends StatefulWidget {
  const _ClinicalDropdownSheet({
    required this.items,
    required this.selected,
    required this.titleBuilder,
    required this.itemEquals,
    required this.sheetTitle,
    required this.searchHint,
    required this.enableSearch,
    required this.onSelectItem,
    required this.onSelectPinned,
    this.itemsHeader,
    this.subtitleBuilder,
    this.leadingBuilder,
    this.searchTokensBuilder,
    this.emptyMessage,
    this.pinnedAction,
  });

  final List<T> items;
  final T? selected;
  final String Function(T item) titleBuilder;
  final String? Function(T item)? subtitleBuilder;
  final Widget Function(BuildContext context, T item, bool isSelected)?
  leadingBuilder;
  final String Function(T item)? searchTokensBuilder;
  final bool Function(T a, T b) itemEquals;
  final String sheetTitle;
  final String searchHint;
  final String? itemsHeader;
  final String? emptyMessage;
  final DropdownPinnedAction? pinnedAction;
  final bool enableSearch;
  final ValueChanged<T> onSelectItem;
  final VoidCallback onSelectPinned;

  @override
  State<_ClinicalDropdownSheet<T>> createState() =>
      _ClinicalDropdownSheetState<T>();
}

class _ClinicalDropdownSheetState<T> extends State<_ClinicalDropdownSheet<T>> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Widget> _buildOptionsList(
    BuildContext context,
    List<T> filtered,
    ClinicalPalette clinical,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return [
      if (widget.pinnedAction != null) ...[
        _PinnedActionTile(
          action: widget.pinnedAction!,
          onTap: widget.onSelectPinned,
        ),
        const SizedBox(height: 16),
      ],
      if (widget.items.isNotEmpty && widget.itemsHeader != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            widget.enableSearch
                ? '${widget.itemsHeader} (${filtered.length})'
                : widget.itemsHeader!,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
        ),
      if (widget.items.isNotEmpty && filtered.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Column(
            children: [
              Icon(
                Icons.search_off_rounded,
                size: 36,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                widget.emptyMessage ?? 'No matches found for "$_query"',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        )
      else
        for (final item in filtered)
          _OptionTile<T>(
            item: item,
            isSelected:
                widget.selected != null &&
                widget.itemEquals(widget.selected as T, item),
            title: widget.titleBuilder(item),
            subtitle: widget.subtitleBuilder?.call(item),
            leading: widget.leadingBuilder?.call(
              context,
              item,
              widget.selected != null &&
                  widget.itemEquals(widget.selected as T, item),
            ),
            clinical: clinical,
            onTap: () => widget.onSelectItem(item),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final q = _query.trim().toLowerCase();

    final filtered = (!widget.enableSearch || q.isEmpty)
        ? widget.items
        : widget.items.where((item) {
            final tokens = widget.searchTokensBuilder != null
                ? widget.searchTokensBuilder!(item)
                : '${widget.titleBuilder(item)} ${widget.subtitleBuilder?.call(item) ?? ''}';
            return tokens.toLowerCase().contains(q);
          }).toList();

    // Compact auto-height sheet when search is OFF (ideal for Gender, Mode, etc.)
    if (!widget.enableSearch) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.sheetTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildOptionsList(context, filtered, clinical),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Tall searchable sheet when search is ON (ideal for Participants, History, etc.)
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.sheetTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _search,
                  autofocus: widget.items.length > 5,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: _buildOptionsList(context, filtered, clinical),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PinnedActionTile extends StatelessWidget {
  const _PinnedActionTile({required this.action, required this.onTap});

  final DropdownPinnedAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: action.isSelected
              ? clinical.standardModeContainer.withValues(alpha: 0.65)
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: action.isSelected
                ? clinical.standardMode.withValues(alpha: 0.5)
                : scheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: clinical.brandGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(action.icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    action.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (action.subtitle != null)
                    Text(
                      action.subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            if (action.isSelected)
              Icon(
                Icons.check_circle_rounded,
                color: clinical.standardMode,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile<T> extends StatelessWidget {
  const _OptionTile({
    required this.item,
    required this.isSelected,
    required this.title,
    required this.clinical,
    required this.onTap,
    this.subtitle,
    this.leading,
  });

  final T item;
  final bool isSelected;
  final String title;
  final String? subtitle;
  final Widget? leading;
  final ClinicalPalette clinical;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? clinical.standardModeContainer.withValues(alpha: 0.65)
                : scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? clinical.standardMode.withValues(alpha: 0.5)
                  : scheme.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  color: clinical.standardMode,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
