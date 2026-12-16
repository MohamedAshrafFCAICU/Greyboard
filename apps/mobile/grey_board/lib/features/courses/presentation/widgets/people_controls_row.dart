import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/app_sub_tab_bar.dart';
import '../bloc/course_people_state.dart';

/// Compact Option 1 header row for [PeopleTabSliver].
///
/// When [showRequestsSegment] is true, displays full-width `Members` /
/// `Requests` pill tabs with individual counts beside a borderless search icon
/// that morphs cleanly (`220ms`) into an auto-focused [AppSearchBar] with a
/// close `×` button. When waitlists are disabled, renders the compact
/// [AppSearchBar] directly.
class PeopleControlsRow extends StatefulWidget {
  final bool showRequestsSegment;
  final CoursePeopleSegment activeSegment;
  final int membersCount;
  final int pendingCount;
  final String searchQuery;
  final ValueChanged<CoursePeopleSegment> onSegmentChanged;
  final ValueChanged<String> onSearchChanged;

  const PeopleControlsRow({
    super.key,
    required this.showRequestsSegment,
    required this.activeSegment,
    required this.membersCount,
    required this.pendingCount,
    required this.searchQuery,
    required this.onSegmentChanged,
    required this.onSearchChanged,
  });

  @override
  State<PeopleControlsRow> createState() => _PeopleControlsRowState();
}

class _PeopleControlsRowState extends State<PeopleControlsRow> {
  late final TextEditingController _controller;
  late bool _isSearchActive;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.searchQuery);
    _isSearchActive = widget.searchQuery.trim().isNotEmpty;
  }

  @override
  void didUpdateWidget(covariant PeopleControlsRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.showRequestsSegment && oldWidget.showRequestsSegment) {
      _isSearchActive = widget.searchQuery.trim().isNotEmpty;
    }
    if (widget.searchQuery != _controller.text &&
        widget.searchQuery.isEmpty &&
        !_isSearchActive) {
      _controller.clear();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() => _isSearchActive = true);
  }

  void _closeSearch() {
    _controller.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    widget.onSearchChanged('');
    if (mounted) {
      setState(() => _isSearchActive = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (!widget.showRequestsSegment) {
      return AppSearchBar(
        key: const Key('people_search_bar'),
        controller: _controller,
        hintText: l10n.peopleSearchHint,
        debounceDuration: const Duration(milliseconds: 180),
        minLength: 1,
        minHeight: 44.0,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 10.0,
        ),
        onSearch: widget.onSearchChanged,
      );
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: AlignmentDirectional.center,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeOutCubic,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: AlignmentDirectional.centerEnd,
          children: [...previousChildren, ?currentChild],
        ),
        transitionBuilder: (child, animation) {
          final textDirection = Directionality.of(context);
          final isSearch = child.key == const Key('people_search_bar');
          final endX = AlignmentDirectional.centerEnd.resolve(textDirection).x;
          final startX = AlignmentDirectional.centerStart
              .resolve(textDirection)
              .x;
          final slideOffset = isSearch
              ? Offset(endX * 0.08, 0)
              : Offset(startX * 0.04, 0);
          final slide = Tween<Offset>(
            begin: slideOffset,
            end: Offset.zero,
          ).animate(animation);
          return ClipRect(
            child: FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: slide,
                child: SizeTransition(
                  sizeFactor: animation,
                  axis: Axis.horizontal,
                  alignment: Alignment(isSearch ? endX : startX, 0.0),
                  child: child,
                ),
              ),
            ),
          );
        },
        child: _isSearchActive
            ? AppSearchBar(
                key: const Key('people_search_bar'),
                clearButtonKey: const Key('people_search_close_button'),
                controller: _controller,
                autofocus: true,
                alwaysShowClear: true,
                minHeight: 44.0,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 10.0,
                ),
                hintText: l10n.peopleSearchHint,
                debounceDuration: const Duration(milliseconds: 180),
                minLength: 1,
                onSearch: widget.onSearchChanged,
                onClearPressed: _closeSearch,
              )
            : Row(
                key: const Key('people_compact_controls_row'),
                children: [
                  Expanded(
                    child: AppSubTabBar<CoursePeopleSegment>(
                      activeValue: widget.activeSegment,
                      onChanged: widget.onSegmentChanged,
                      items: [
                        AppSubTabItem<CoursePeopleSegment>(
                          value: CoursePeopleSegment.members,
                          label: l10n.peopleMembersSegment,
                          icon: AppIcons.students,
                          count: widget.membersCount,
                          buttonKey: const Key('people_segment_members'),
                        ),
                        AppSubTabItem<CoursePeopleSegment>(
                          value: CoursePeopleSegment.requests,
                          label: l10n.peopleRequestsTabLabel,
                          icon: AppIcons.waitlist,
                          count: widget.pendingCount,
                          buttonKey: const Key('people_segment_requests'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton(
                    key: const Key('people_search_toggle_button'),
                    tooltip: l10n.peopleSearchHint,
                    onPressed: _openSearch,
                    constraints: const BoxConstraints(
                      minWidth: 44.0,
                      minHeight: 44.0,
                    ),
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                      ),
                    ),
                    icon: Icon(
                      AppIcons.search,
                      size: 22.0,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
