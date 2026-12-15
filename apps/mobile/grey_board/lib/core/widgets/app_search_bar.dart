import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/theme.dart';
import '../utils/search_debouncer.dart';

/// Reusable search input with integrated SearchDebouncer and 80dp bottom scroll clearance.
class AppSearchBar extends StatefulWidget {
  final ValueChanged<String> onSearch;
  final String? hintText;
  final String? initialQuery;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final Duration debounceDuration;
  final int minLength;
  final double borderRadius;
  final EdgeInsetsGeometry contentPadding;
  final bool autofocus;

  final double minHeight;
  final bool alwaysShowClear;
  final VoidCallback? onClearPressed;
  final Key? clearButtonKey;

  const AppSearchBar({
    super.key,
    required this.onSearch,
    this.hintText,
    this.initialQuery,
    this.controller,
    this.focusNode,
    this.debounceDuration = AppConstants.searchDebounceDuration,
    this.minLength = AppConstants.searchMinLength,
    this.borderRadius = 14.0,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: 14.0,
    ),
    this.autofocus = false,
    this.minHeight = 52.0,
    this.alwaysShowClear = false,
    this.onClearPressed,
    this.clearButtonKey,
  });

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  late final SearchDebouncer _debouncer;
  bool _ownsController = false;
  bool _ownsFocusNode = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else {
      _controller = TextEditingController(text: widget.initialQuery ?? '');
      _ownsController = true;
    }

    if (widget.focusNode != null) {
      _focusNode = widget.focusNode!;
    } else {
      _focusNode = FocusNode();
      _ownsFocusNode = true;
    }

    _debouncer = SearchDebouncer(
      debounceDuration: widget.debounceDuration,
      minLength: widget.minLength,
      immediateOnClear: true,
    );
  }

  @override
  void dispose() {
    _debouncer.dispose();
    if (_ownsController) _controller.dispose();
    if (_ownsFocusNode) _focusNode.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _controller.clear();
    _debouncer.onQueryChanged('', widget.onSearch);
    widget.onClearPressed?.call();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final isDark = theme.isDark;

    final fill = isOled
        ? AppColors.oledSurface
        : (isDark
              ? theme.colorScheme.surfaceContainer
              : AppColors.lightInputFill);
    final border = isOled
        ? AppColors.oledBorder
        : (isDark ? theme.colorScheme.outline : AppColors.lightBorder);

    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      textAlignVertical: TextAlignVertical.center,
      style:
          theme.textTheme.bodyLarge?.copyWith(fontSize: 15.5) ??
          const TextStyle(fontSize: 15.5),
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      // Rule 3.4 Mandated clearance for on-screen keyboards
      scrollPadding: const EdgeInsets.only(bottom: 80.0, top: 20.0),
      textInputAction: TextInputAction.search,
      onSubmitted: (query) =>
          _debouncer.submitImmediately(query, widget.onSearch),
      onChanged: (val) {
        setState(() {});
        _debouncer.onQueryChanged(val, widget.onSearch);
      },
      decoration: InputDecoration(
        filled: true,
        fillColor: fill,
        hintText: widget.hintText,
        constraints: BoxConstraints(minHeight: widget.minHeight),
        contentPadding: widget.contentPadding,
        prefixIconConstraints: BoxConstraints(
          minWidth: 44.0,
          minHeight: widget.minHeight,
        ),
        suffixIconConstraints: BoxConstraints(
          minWidth: 44.0,
          minHeight: widget.minHeight,
        ),
        prefixIcon: const Icon(
          AppIcons.search,
          size: 20.0,
          color: Color(0xFF64748B),
        ),
        suffixIcon: (widget.alwaysShowClear || _controller.text.isNotEmpty)
            ? IconButton(
                key: widget.clearButtonKey,
                icon: const Icon(AppIcons.clear, size: 18.0),
                onPressed: _clearSearch,
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          borderSide: BorderSide(
            color: isOled ? AppColors.oledBorder : AppColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
