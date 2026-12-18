import 'package:equatable/equatable.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../channel/params.dart';
import '../channel/view_types.dart';
import '../style/sf_symbol.dart';
import '../utils/platform_view_builder.dart';
import '../style/tab_bar_search_item.dart';
import '../utils/icon_renderer.dart';
import '../utils/platform_view_guard.dart';
import '../utils/version_detector.dart';
import '../utils/theme_helper.dart';
import 'icon.dart';

/// Immutable data describing a single tab bar item.
///
/// Provide at least a [label] or an [icon] (or both). Use [CNIcon] to
/// supply any icon source — SF Symbols, xcasset catalog entries, Flutter asset
/// paths, or raw bytes (PNG/JPG/SVG):
///
/// ```dart
/// CNTabBarItem(label: 'Home',   icon: CNIcon.symbol('house.fill'))
/// CNTabBarItem(label: 'Inbox',  icon: CNIcon.asset('assets/inbox.svg'))
/// CNTabBarItem(label: 'Photos', icon: CNIcon.xcasset('TabPhotos'))
/// ```
class CNTabBarItem extends Equatable {
  /// Creates a tab bar item description.
  const CNTabBarItem({
    this.label,
    this.icon,
    this.activeIcon,
    this.badge,
    this.badgeColor,
  });

  /// Optional tab item label.
  final String? label;

  /// Icon for the unselected state.
  ///
  /// Accepts any [CNIcon] source:
  /// - [CNIcon.symbol] — SF Symbol
  /// - [CNIcon.xcasset] — app bundle asset catalog
  /// - [CNIcon.asset] — Flutter asset path (svg/png/jpg auto-detected)
  /// - [CNIcon.png] / [CNIcon.jpg] / [CNIcon.svg] — raw bytes
  final CNIcon? icon;

  /// Icon for the selected state.
  /// Falls back to [icon] when not provided.
  final CNIcon? activeIcon;

  /// Optional badge to display on the tab bar item.
  /// Use [null] for no badge, [CNTabBarItem.badgeDot] (empty string) for a
  /// dot-only indicator, or a non-empty string for badge text (e.g. a count).
  /// On iOS, this displays as a red badge; on macOS, badges are not supported.
  final String? badge;

  /// Optional badge background color for this item.
  ///
  /// On iOS, this sets the badge background color for text badges and is also
  /// used for dot-only badges (when [badge] is [CNTabBarItem.badgeDot]).
  final Color? badgeColor;

  /// Value for [badge] that shows a dot with no number or text.
  static const String badgeDot = '';

  @override
  List<Object?> get props => [label, icon, activeIcon, badge, badgeColor];
}

/// Configuration for a non-selectable action displayed in the center of a
/// native tab bar.
///
/// The action does not participate in [CNTabBar.currentIndex]. On iOS 26+ it
/// is rendered as a native prominent Liquid Glass button between the left and
/// right tab groups.
class CNTabBarCenterAction extends Equatable {
  /// Creates a centered non-selectable tab bar action.
  const CNTabBarCenterAction({
    this.icon = const CNIcon.symbol('plus'),
    this.tint,
    this.size = 44,
    this.verticalOffset = 0,
    this.accessibilityLabel,
    this.disablePressEffects = false,
  });

  /// Icon rendered in the center action.
  final CNIcon icon;

  /// Prominent Liquid Glass tint.
  final Color? tint;

  /// Width and height of the action button.
  final double size;

  /// Vertical offset from the native tab bar's safe-area center. Ignored on
  /// iPad with iOS 26+, where the action follows the Liquid Glass platter.
  final double verticalOffset;

  /// Native accessibility label announced for the action.
  final String? accessibilityLabel;

  /// Whether to keep the button's scale and colors unchanged while pressed.
  final bool disablePressEffects;

  @override
  List<Object?> get props => [
        icon,
        tint,
        size,
        verticalOffset,
        accessibilityLabel,
        disablePressEffects
      ];
}

/// A Cupertino-native tab bar. Uses native UITabBar/NSTabView style visuals.
///
/// On iOS 26+, supports a dedicated search tab that follows Apple's native
/// behavior: appearing as a floating circular button that expands into a
/// full search bar when tapped.
///
/// Example with search:
/// ```dart
/// CNTabBar(
///   items: [
///     CNTabBarItem(label: 'Home', icon: CNIcon.symbol('house.fill')),
///     CNTabBarItem(label: 'Profile', icon: CNIcon.symbol('person.fill')),
///   ],
///   currentIndex: _index,
///   onTap: (i) => setState(() => _index = i),
///   searchItem: CNTabBarSearchItem(
///     placeholder: 'Find customer',
///     onSearchChanged: (query) => filterResults(query),
///   ),
/// )
/// ```
class CNTabBar extends StatefulWidget {
  /// Creates a Cupertino-native tab bar.
  ///
  /// According to Apple's Human Interface Guidelines, tab bars should contain
  /// 3-5 tabs for optimal usability. More than 5 tabs can make the interface
  /// cluttered and reduce tappability.
  const CNTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.tint,
    this.backgroundColor,
    this.iconSize,
    this.height,
    this.split = false,
    this.rightCount = 1,
    this.shrinkCentered = true,
    this.splitSpacing =
        12.0, // Apple's recommended spacing for visual separation
    this.splitRightAsButton = false,
    this.centerAction,
    this.onCenterActionTap,
    this.onCenterActionLongPress,
    this.searchItem,
    this.searchController,
    this.labelStyle,
    this.activeLabelStyle,
    this.forceCompactLayout = false,
  })  : assert(items.length >= 2, 'Tab bar must have at least 2 items'),
        assert(
          items.length <= 5,
          'Tab bar should have 5 or fewer items for optimal usability',
        ),
        assert(rightCount >= 1, 'Right count must be at least 1'),
        assert(
          rightCount < items.length || searchItem != null,
          'Right count must be less than total items',
        ),
        assert(
          centerAction == null || items.length % 2 == 0,
          'Center action requires an even number of tab items',
        );

  /// Items to display in the tab bar.
  final List<CNTabBarItem> items;

  /// The index of the currently selected item.
  final int currentIndex;

  /// Called when the user selects a new item.
  final ValueChanged<int> onTap;

  /// Accent/tint color.
  final Color? tint;

  /// Background color for the bar.
  final Color? backgroundColor;

  /// Default icon size when item icon does not specify one.
  final double? iconSize;

  /// Fixed height; if null uses intrinsic height reported by native view.
  final double? height;

  /// When true, splits items between left and right sections.
  ///
  /// This follows Apple's HIG guidelines for organizing related tab functions
  /// into logical groups with clear visual separation.
  ///
  /// Note: When [searchItem] is provided, split mode is automatically enabled
  /// with the search tab appearing as a floating button on the right.
  final bool split;

  /// How many trailing items to pin right when [split] is true.
  ///
  /// Must be less than the total number of items. Follows Apple's HIG
  /// recommendation for maintaining balanced visual hierarchy.
  ///
  /// Note: When [searchItem] is provided, this value is ignored as the
  /// search tab automatically becomes the right-side floating element.
  final int rightCount; // how many trailing items to pin right when split

  /// When true, centers the split groups more tightly.
  final bool shrinkCentered;

  /// When true, the native bar always uses the compact (phone) layout with
  /// icons stacked above labels, instead of the shorter inline-label layout
  /// UIKit picks in regular width such as iPad. Requires iOS 17.
  final bool forceCompactLayout;

  /// Gap between left/right halves when split.
  ///
  /// Defaults to 12pt following Apple's HIG recommendations for visual separation.
  final double splitSpacing; // gap between left/right halves when split

  /// When true and [split] is enabled, the right-side items act as plain
  /// buttons instead of selectable tabs. Tapping them fires [onTap] but
  /// does not change the visual selection — selection is controlled solely
  /// by [currentIndex].
  final bool splitRightAsButton;

  /// Optional native action displayed between two balanced tab groups.
  ///
  /// The action is independent from tab selection and requires an even number
  /// of [items].
  final CNTabBarCenterAction? centerAction;

  /// Called when the native center action is tapped.
  final VoidCallback? onCenterActionTap;

  /// Called when the native center action is long-pressed.
  final VoidCallback? onCenterActionLongPress;

  /// Optional search tab configuration.
  ///
  /// When provided, adds a dedicated search tab that follows iOS 26's native
  /// behavior:
  /// - Appears as a separate floating circular button on the right
  /// - Expands into a full search bar when tapped
  /// - Collapses other tabs during search
  ///
  /// On iOS < 26, the search behavior is simulated using Flutter widgets.
  final CNTabBarSearchItem? searchItem;

  /// Optional controller for programmatic search management.
  ///
  /// Use this to:
  /// - Activate/deactivate search programmatically
  /// - Set or clear the search text
  /// - Listen to search state changes
  final CNTabBarSearchController? searchController;

  /// Text style for unselected tab item labels.
  ///
  /// On native iOS, applied via `UITabBarAppearance` title text attributes
  /// for the normal state. On the Flutter fallback this is passed to [Text.style].
  final TextStyle? labelStyle;

  /// Text style for the selected tab item label.
  ///
  /// On native iOS, applied via `UITabBarAppearance` for the selected state.
  /// On macOS (NSSegmentedControl-based tab bar), per-state label styling
  /// is not supported — font is applied to all states.
  final TextStyle? activeLabelStyle;

  @override
  State<CNTabBar> createState() => _CNTabBarState();
}

class _CNTabBarState extends State<CNTabBar> {
  MethodChannel? _channel;
  int? _lastIndex;
  int? _lastTint;
  int? _lastBg;
  bool? _lastIsDark;
  double? _intrinsicHeight;
  double? _intrinsicWidth;
  List<String>? _lastLabels;
  List<String>? _lastSymbols;
  List<String>? _lastActiveSymbols;
  List<String?>? _lastBadges;
  List<int?>? _lastBadgeColors;
  List<CNTabBarItem>? _lastItems;
  bool? _lastSplit;
  int? _lastRightCount;
  double? _lastSplitSpacing;
  bool? _lastSplitRightAsButton;
  Map<String, dynamic>? _lastLabelStyle;
  Map<String, dynamic>? _lastActiveLabelStyle;
  double? _lastCenterActionVerticalOffset;

  /// Cached future that resolves to creation params. Reused across rebuilds to
  /// avoid jank. When resolved, we build the platform view in build() so
  /// _intrinsicHeight is used once the native view reports it.
  Future<Map<String, dynamic>?>? _nativeTabBarFuture;

  // Search state
  bool _isSearchActive = false;
  String _searchText = '';
  FocusNode? _searchFocusNode;

  bool get _isDark => ThemeHelper.isDark(context);
  Color? get _effectiveTint =>
      widget.tint ?? ThemeHelper.getPrimaryColor(context);

  // Whether search mode is enabled
  bool get _hasSearch => widget.searchItem != null;

  @override
  void initState() {
    super.initState();
    widget.searchController?.addListener(_onSearchControllerChanged);
    if (_hasSearch) {
      _searchFocusNode = FocusNode();
    }
    if (!PlatformViewGuard.isReady) {
      PlatformViewGuard.ensureScheduled();
      PlatformViewGuard.readyNotifier.addListener(_onPlatformViewGuardReady);
    }
    _nativeTabBarFuture = _createNativeTabBarFuture();
  }

  void _onPlatformViewGuardReady() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant CNTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Handle controller changes
    if (oldWidget.searchController != widget.searchController) {
      oldWidget.searchController?.removeListener(_onSearchControllerChanged);
      widget.searchController?.addListener(_onSearchControllerChanged);
    }
    // Handle search item changes
    if (_hasSearch && _searchFocusNode == null) {
      _searchFocusNode = FocusNode();
    }
    if (_shouldRecreateNativeTabBar(oldWidget)) {
      setState(() {
        _nativeTabBarFuture = _createNativeTabBarFuture();
      });
    }
    _syncPropsToNativeIfNeeded();
  }

  /// True when items or config that affect native creation params have changed.
  bool _shouldRecreateNativeTabBar(CNTabBar oldWidget) {
    if (widget.items.length != oldWidget.items.length) return true;
    // Parents commonly create a new List on every build. List identity does
    // not represent a native structure change; item value changes with the
    // same length are synchronized through setItems below.
    if (widget.searchItem != oldWidget.searchItem) return true;
    if (widget.split != oldWidget.split) return true;
    if (widget.rightCount != oldWidget.rightCount) return true;
    if (widget.splitSpacing != oldWidget.splitSpacing) return true;
    if (widget.iconSize != oldWidget.iconSize) return true;
    if (widget.height != oldWidget.height) return true;
    if (widget.centerAction != oldWidget.centerAction) return true;
    return false;
  }

  Future<Map<String, dynamic>?> _createNativeTabBarFuture() async {
    // Yield to a microtask so this always runs after initState/didUpdateWidget
    // returns. Context-dependent helpers (MediaQuery, CupertinoTheme) are only
    // reliable once the widget is fully inserted into the tree.
    await Future<void>.microtask(() {});
    if (!mounted) return null;
    return _computeCreationParams();
  }

  @override
  void dispose() {
    widget.searchController?.removeListener(_onSearchControllerChanged);
    _searchFocusNode?.dispose();
    PlatformViewGuard.readyNotifier.removeListener(_onPlatformViewGuardReady);
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _onSearchControllerChanged() {
    final controller = widget.searchController;
    if (controller == null) return;

    // Sync controller state to native
    final ch = _channel;
    if (ch == null) return;

    try {
      if (controller.isActive != _isSearchActive) {
        if (controller.isActive) {
          ch.invokeMethod('activateSearch');
        } else {
          ch.invokeMethod('deactivateSearch');
        }
        _isSearchActive = controller.isActive;
      }

      if (controller.text != _searchText) {
        ch.invokeMethod('setSearchText', {'text': controller.text});
        _searchText = controller.text;
      }
    } catch (e) {
      // Ignore MissingPluginException during hot reload or view recreation
    }
  }

  @override
  Widget build(BuildContext context) {
    // Check if we should use native platform view
    final isIOSOrMacOS = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    final shouldUseNative = isIOSOrMacOS &&
        PlatformVersion.shouldUseNativeGlass &&
        PlatformViewGuard.isReady;

    // Fallback to Flutter widgets for non-iOS/macOS, iOS/macOS < 26, or while guard is not ready
    if (!shouldUseNative) {
      return _buildFlutterFallback(context);
    }

    // Resolve to creation params; build widget each time so _intrinsicHeight is used after native reports it.
    return FutureBuilder<Map<String, dynamic>?>(
      future: _nativeTabBarFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) {
          return SizedBox(height: widget.height ?? 50, width: double.infinity);
        }
        final creationParams = Map<String, dynamic>.from(snapshot.data!);
        creationParams['selectedIndex'] = widget.currentIndex;
        return _buildNativeTabBarPlatformView(context, creationParams);
      },
    );
  }

  Future<Map<String, dynamic>?> _computeCreationParams() async {
    // Capture all context-derived values before any async operations
    final capturedDevicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    final capturedIsDark = _isDark;
    final capturedStyle = encodeStyle(context, tint: _effectiveTint);
    final capturedBackgroundColor = resolveColorToArgb(
      widget.backgroundColor,
      context,
    );
    final capturedLabelStyle = encodeTextStyle(widget.labelStyle, context);
    final capturedActiveLabelStyle = encodeTextStyle(
      widget.activeLabelStyle,
      context,
    );
    final centerAction = widget.centerAction;
    final centerActionIcon = centerAction?.icon.toMap();
    final capturedSearchStyle =
        _hasSearch ? _buildSearchStyleParams(context) : null;

    final labels = widget.items.map((e) => e.label ?? '').toList();
    final badges = widget.items.map((e) => e.badge).toList();
    final badgeColors = widget.items
        .map((e) => resolveColorToArgb(e.badgeColor, context))
        .toList();

    // Extract SF Symbol names (only for symbol-type assets)
    final symbols = widget.items
        .map((e) => e.icon?.toMap()['iconName'] as String? ?? '')
        .toList();
    final activeSymbols = widget.items
        .map(
          (e) => (e.activeIcon ?? e.icon)?.toMap()['iconName'] as String? ?? '',
        )
        .toList();

    // Resolve Flutter asset paths (skipped for xcasset — native loads those by name)
    final imageAssetPaths = await Future.wait(
      widget.items.map((e) async {
        final asset = e.icon;
        if (asset == null || asset.assetPath.isEmpty) return '';
        if ((asset.xcassetName ?? '').isNotEmpty) return '';
        return await resolveAssetPathForPixelRatio(asset.assetPath);
      }),
    );
    final activeImageAssetPaths = await Future.wait(
      widget.items.map((e) async {
        final asset = e.activeIcon;
        if (asset == null || asset.assetPath.isEmpty) return '';
        if ((asset.xcassetName ?? '').isNotEmpty) return '';
        return await resolveAssetPathForPixelRatio(asset.assetPath);
      }),
    );

    if (!mounted) return null;

    final sizes =
        widget.items.map((e) => widget.iconSize ?? e.icon?.size.width).toList();
    final colors = widget.items
        .map((e) => resolveColorToArgb(e.icon?.color, context))
        .toList();

    final imageAssetData = widget.items.map((e) => e.icon?.imageData).toList();
    final activeImageAssetData =
        widget.items.map((e) => e.activeIcon?.imageData).toList();
    final imageAssetXcassetNames =
        widget.items.map((e) => e.icon?.xcassetName ?? '').toList();
    final activeImageAssetXcassetNames =
        widget.items.map((e) => e.activeIcon?.xcassetName ?? '').toList();

    // Auto-detect format from resolved path or magic bytes
    final imageAssetFormats = await Future.wait(
      widget.items.asMap().entries.map((entry) async {
        final e = entry.value;
        if (e.icon == null) return '';
        final resolvedPath = imageAssetPaths[entry.key];
        return e.icon!.imageFormat ??
            detectImageFormat(resolvedPath, e.icon!.imageData) ??
            '';
      }),
    );
    final activeImageAssetFormats = await Future.wait(
      widget.items.asMap().entries.map((entry) async {
        final e = entry.value;
        if (e.activeIcon == null) return '';
        final resolvedPath = activeImageAssetPaths[entry.key];
        return e.activeIcon!.imageFormat ??
            detectImageFormat(resolvedPath, e.activeIcon!.imageData) ??
            '';
      }),
    );

    if (!mounted) return null;

    final creationParams = <String, dynamic>{
      'labels': labels,
      'sfSymbols': symbols,
      'activeSfSymbols': activeSymbols,
      'badges': badges,
      'badgeColors': badgeColors,
      'imageAssetPaths': imageAssetPaths,
      'activeImageAssetPaths': activeImageAssetPaths,
      'imageAssetData': imageAssetData,
      'activeImageAssetData': activeImageAssetData,
      'imageAssetXcassetNames': imageAssetXcassetNames,
      'activeImageAssetXcassetNames': activeImageAssetXcassetNames,
      'imageAssetFormats': imageAssetFormats,
      'activeImageAssetFormats': activeImageAssetFormats,
      'iconScale': capturedDevicePixelRatio,
      'sfSymbolSizes': sizes,
      'sfSymbolColors': colors,
      'selectedIndex': widget.currentIndex,
      'isDark': capturedIsDark,
      'split': _hasSearch ? true : widget.split,
      'rightCount': widget.rightCount,
      'splitSpacing': widget.splitSpacing,
      'splitRightAsButton': widget.splitRightAsButton,
      'forceCompactLayout': widget.forceCompactLayout,
      if (centerAction != null) ...{
        'hasCenterAction': true,
        'centerActionSymbol':
            centerActionIcon?['iconName'] as String? ?? 'plus',
        'centerActionSize': centerAction.size,
        'centerActionVerticalOffset': centerAction.verticalOffset,
        'centerActionIconSize': centerAction.icon.size.width > 0
            ? centerAction.icon.size.width
            : 24,
        'centerActionTint': resolveColorToArgb(centerAction.tint, context),
        'centerActionAccessibilityLabel': centerAction.accessibilityLabel ?? '',
        'centerActionDisablePressEffects': centerAction.disablePressEffects,
      },
      'style': capturedStyle
        ..addAll({
          if (capturedBackgroundColor != null)
            'backgroundColor': capturedBackgroundColor,
        }),
      if (_hasSearch) ...{
        'hasSearch': true,
        'searchPlaceholder': widget.searchItem!.placeholder,
        'searchLabel': widget.searchItem!.label,
        'searchSymbol': widget.searchItem!.icon?.name ?? 'magnifyingglass',
        'searchActiveSymbol': widget.searchItem!.activeIcon?.name ??
            widget.searchItem!.icon?.name ??
            'magnifyingglass',
        'automaticallyActivatesSearch':
            widget.searchItem!.automaticallyActivatesSearch,
        if (capturedSearchStyle != null) 'searchStyle': capturedSearchStyle,
      },
      if (capturedLabelStyle != null) 'labelStyle': capturedLabelStyle,
      if (capturedActiveLabelStyle != null)
        'activeLabelStyle': capturedActiveLabelStyle,
    };

    return creationParams;
  }

  Map<String, dynamic> _buildSearchStyleParams(BuildContext context) {
    final style = widget.searchItem?.style ?? const CNTabBarSearchStyle();
    return {
      if (style.iconSize != null) 'iconSize': style.iconSize,
      if (style.iconColor != null)
        'iconColor': resolveColorToArgb(style.iconColor, context),
      if (style.activeIconColor != null)
        'activeIconColor': resolveColorToArgb(style.activeIconColor, context),
      if (style.searchBarBackgroundColor != null)
        'searchBarBackgroundColor': resolveColorToArgb(
          style.searchBarBackgroundColor,
          context,
        ),
      if (style.searchBarTextColor != null)
        'searchBarTextColor': resolveColorToArgb(
          style.searchBarTextColor,
          context,
        ),
      if (style.searchBarPlaceholderColor != null)
        'searchBarPlaceholderColor': resolveColorToArgb(
          style.searchBarPlaceholderColor,
          context,
        ),
      if (style.clearButtonColor != null)
        'clearButtonColor': resolveColorToArgb(style.clearButtonColor, context),
      if (style.buttonSize != null) 'buttonSize': style.buttonSize,
      if (style.searchBarHeight != null)
        'searchBarHeight': style.searchBarHeight,
      if (style.searchBarBorderRadius != null)
        'searchBarBorderRadius': style.searchBarBorderRadius,
      if (style.searchBarPadding != null) ...{
        'searchBarPaddingLeft': style.searchBarPadding!.left,
        'searchBarPaddingRight': style.searchBarPadding!.right,
        'searchBarPaddingTop': style.searchBarPadding!.top,
        'searchBarPaddingBottom': style.searchBarPadding!.bottom,
      },
      if (style.contentPadding != null) ...{
        'contentPaddingLeft': style.contentPadding!.left,
        'contentPaddingRight': style.contentPadding!.right,
        'contentPaddingTop': style.contentPadding!.top,
        'contentPaddingBottom': style.contentPadding!.bottom,
      },
      if (style.spacing != null) 'spacing': style.spacing,
      if (style.animationDuration != null)
        'animationDuration': style.animationDuration!.inMilliseconds,
      'showClearButton': style.showClearButton,
      if (style.collapsedTabIcon != null)
        'collapsedTabIcon': style.collapsedTabIcon!.name,
    };
  }

  Widget _buildNativeTabBarPlatformView(
    BuildContext context,
    Map<String, dynamic> creationParams,
  ) {
    const viewType = ViewTypes.cupertinoNativeTabBar;
    // Keep the platform view stable for ordinary rebuilds, but recreate it when
    // native structure changes so removed items/actions do not remain mounted.
    final platformView = buildCupertinoPlatformView(
      context,
      key: ValueKey<String>(
        'CupertinoNativeTabBar_'
        '${widget.items.length}_'
        '${widget.centerAction != null}_'
        '${widget.split}_'
        '${widget.searchItem != null}_'
        '${widget.forceCompactLayout}',
      ),
      viewType: viewType,
      creationParams: creationParams,
      onPlatformViewCreated: _onCreated,
    );

    final h = widget.height ?? _intrinsicHeight ?? 50.0;
    if (!widget.split && widget.shrinkCentered) {
      final w = _intrinsicWidth;
      return ClipRect(
        child: SizedBox(height: h, width: w, child: platformView),
      );
    }
    return ClipRect(
      child: SizedBox(height: h, child: platformView),
    );
  }

  void _onCreated(int id) {
    final ch = ViewTypes.methodChannelFor(ViewTypes.cupertinoNativeTabBar, id);
    _channel = ch;
    ch.setMethodCallHandler(_onMethodCall);
    _lastIndex = widget.currentIndex;
    _lastTint = resolveColorToArgb(_effectiveTint, context);
    _lastBg = resolveColorToArgb(widget.backgroundColor, context);
    _lastIsDark = _isDark;
    _requestIntrinsicSize();
    _cacheItems();
    _lastSplit = widget.split;
    _lastRightCount = widget.rightCount;
    _lastSplitSpacing = widget.splitSpacing;
    _lastSplitRightAsButton = widget.splitRightAsButton;
    _lastLabelStyle = encodeTextStyle(widget.labelStyle, context);
    _lastActiveLabelStyle = encodeTextStyle(widget.activeLabelStyle, context);
    ch.invokeMethod(
        'setSelectedIndex', {'index': widget.currentIndex}).catchError((_) {});
    // The view was built from creation params computed earlier; the offset may
    // have changed since (e.g. the bottom safe area arrived after launch).
    _lastCenterActionVerticalOffset = null;
    _syncCenterActionVerticalOffset(ch);
  }

  /// Creation params are only read once and the platform view's key does not
  /// include the offset, so later changes must be pushed explicitly.
  Future<void> _syncCenterActionVerticalOffset(MethodChannel ch) async {
    final offset = widget.centerAction?.verticalOffset;
    if (offset == null || offset == _lastCenterActionVerticalOffset) return;
    _lastCenterActionVerticalOffset = offset;
    try {
      await ch.invokeMethod('setCenterActionVerticalOffset', {'offset': offset});
    } catch (_) {
      // Ignore MissingPluginException during hot reload or view recreation
    }
  }

  Future<dynamic> _onMethodCall(MethodCall call) async {
    if (call.method == 'valueChanged') {
      final args = call.arguments as Map?;
      final idx = (args?['index'] as num?)?.toInt();
      if (idx != null) {
        final leftCount = widget.items.length - widget.rightCount;
        final isRightButton =
            widget.split && widget.splitRightAsButton && idx >= leftCount;
        debugPrint(
          '[CNTabBar Dart] valueChanged idx:$idx lastIndex:$_lastIndex isRightButton:$isRightButton currentIndex:${widget.currentIndex}',
        );
        if (isRightButton) {
          // Button mode: always fire callback, don't update _lastIndex
          widget.onTap(idx);
        } else if (idx != _lastIndex) {
          widget.onTap(idx);
          _lastIndex = idx;
        }
      }
    } else if (call.method == 'centerActionTapped') {
      widget.onCenterActionTap?.call();
    } else if (call.method == 'centerActionLongPressed') {
      widget.onCenterActionLongPress?.call();
    } else if (call.method == 'searchTextChanged') {
      final args = call.arguments as Map?;
      final text = args?['text'] as String? ?? '';
      _searchText = text;
      widget.searchItem?.onSearchChanged?.call(text);
      widget.searchController?.updateFromNative(text: text);
    } else if (call.method == 'searchActiveChanged') {
      final args = call.arguments as Map?;
      final isActive = args?['isActive'] as bool? ?? false;
      setState(() => _isSearchActive = isActive);
      widget.searchItem?.onSearchActiveChanged?.call(isActive);
      widget.searchController?.updateFromNative(isActive: isActive);
    } else if (call.method == 'searchSubmitted') {
      final args = call.arguments as Map?;
      final text = args?['text'] as String? ?? '';
      widget.searchItem?.onSearchSubmit?.call(text);
    }
    return null;
  }

  Future<void> _syncPropsToNativeIfNeeded() async {
    final ch = _channel;
    if (ch == null) return;
    // Capture theme-dependent values before awaiting
    final idx = widget.currentIndex;
    final tint = resolveColorToArgb(_effectiveTint, context);
    final bg = resolveColorToArgb(widget.backgroundColor, context);
    final iconScale = MediaQuery.of(context).devicePixelRatio;

    try {
      if (_lastIndex != idx) {
        debugPrint(
          '[CNTabBar Dart] _syncProps calling setSelectedIndex idx:$idx (was _lastIndex:$_lastIndex)',
        );
        await ch.invokeMethod('setSelectedIndex', {'index': idx});
        _lastIndex = idx;
      }

      final style = <String, dynamic>{};
      if (_lastTint != tint && tint != null) {
        style['tint'] = tint;
        _lastTint = tint;
      }
      if (_lastBg != bg && bg != null) {
        style['backgroundColor'] = bg;
        _lastBg = bg;
      }
      if (style.isNotEmpty) {
        await ch.invokeMethod('setStyle', style);
      }

      // Items update (for hot reload or dynamic changes)
      final labels = widget.items.map((e) => e.label ?? '').toList();
      final symbols = widget.items
          .map((e) => e.icon?.toMap()['iconName'] as String? ?? '')
          .toList();
      final activeSymbols = widget.items
          .map(
            (e) =>
                (e.activeIcon ?? e.icon)?.toMap()['iconName'] as String? ?? '',
          )
          .toList();
      final badges = widget.items.map((e) => e.badge).toList();
      final badgeColors = widget.items
          .map((e) => resolveColorToArgb(e.badgeColor, context))
          .toList();

      // Fast path: if ONLY badges changed, use lightweight setBadges method
      final badgesChanged = !listEquals(_lastBadges, badges);
      final badgeColorsChanged = !listEquals(_lastBadgeColors, badgeColors);
      final labelsChanged = _lastLabels?.join('|') != labels.join('|');
      final symbolsChanged = _lastSymbols?.join('|') != symbols.join('|');
      final activeSymbolsChanged =
          _lastActiveSymbols?.join('|') != activeSymbols.join('|');
      final iconsChanged = !listEquals(widget.items, _lastItems);

      if ((badgesChanged || badgeColorsChanged) &&
          !labelsChanged &&
          !symbolsChanged &&
          !activeSymbolsChanged &&
          !iconsChanged) {
        // Only badges changed - use lightweight update
        await ch.invokeMethod('setBadges', {
          'badges': badges,
          'badgeColors': badgeColors,
        });
        _lastBadges = badges;
        _lastBadgeColors = badgeColors;
        return;
      }

      // Check if any item property changed
      if (labelsChanged ||
          symbolsChanged ||
          activeSymbolsChanged ||
          badgesChanged ||
          badgeColorsChanged ||
          iconsChanged) {
        final sizes = widget.items
            .map((e) => widget.iconSize ?? e.icon?.size.width)
            .toList();

        // Resolve Flutter asset paths
        final imageAssetPaths = await Future.wait(
          widget.items.map((e) async {
            final asset = e.icon;
            if (asset == null || asset.assetPath.isEmpty) return '';
            if ((asset.xcassetName ?? '').isNotEmpty) return '';
            return await resolveAssetPathForPixelRatio(asset.assetPath);
          }),
        );
        if (!mounted) return;
        final activeImageAssetPaths = await Future.wait(
          widget.items.map((e) async {
            final asset = e.activeIcon;
            if (asset == null || asset.assetPath.isEmpty) return '';
            if ((asset.xcassetName ?? '').isNotEmpty) return '';
            return await resolveAssetPathForPixelRatio(asset.assetPath);
          }),
        );
        if (!mounted) return;

        final imageAssetData =
            widget.items.map((e) => e.icon?.imageData).toList();
        final activeImageAssetData =
            widget.items.map((e) => e.activeIcon?.imageData).toList();
        final imageAssetXcassetNames =
            widget.items.map((e) => e.icon?.xcassetName ?? '').toList();
        final activeImageAssetXcassetNames =
            widget.items.map((e) => e.activeIcon?.xcassetName ?? '').toList();
        final imageAssetFormats = widget.items
            .asMap()
            .entries
            .map(
              (entry) =>
                  entry.value.icon?.imageFormat ??
                  detectImageFormat(
                    imageAssetPaths[entry.key],
                    entry.value.icon?.imageData,
                  ) ??
                  '',
            )
            .toList();
        final activeImageAssetFormats = widget.items
            .asMap()
            .entries
            .map(
              (entry) =>
                  entry.value.activeIcon?.imageFormat ??
                  detectImageFormat(
                    activeImageAssetPaths[entry.key],
                    entry.value.activeIcon?.imageData,
                  ) ??
                  '',
            )
            .toList();

        await ch.invokeMethod('setItems', {
          'labels': labels,
          'sfSymbols': symbols,
          'activeSfSymbols': activeSymbols,
          'badges': badges,
          'badgeColors': badgeColors,
          'imageAssetPaths': imageAssetPaths,
          'activeImageAssetPaths': activeImageAssetPaths,
          'imageAssetData': imageAssetData,
          'activeImageAssetData': activeImageAssetData,
          'imageAssetFormats': imageAssetFormats,
          'activeImageAssetFormats': activeImageAssetFormats,
          'iconScale': iconScale,
          'sfSymbolSizes': sizes,
          'imageAssetXcassetNames': imageAssetXcassetNames,
          'activeImageAssetXcassetNames': activeImageAssetXcassetNames,
          'selectedIndex': widget.currentIndex,
        });
        _lastLabels = labels;
        _lastSymbols = symbols;
        _lastActiveSymbols = activeSymbols;
        _lastBadges = badges;
        _lastBadgeColors = badgeColors;
        _lastItems = List.of(widget.items);
        _requestIntrinsicSize();
      }

      // Structural layout updates (require tab bar recreation)
      if (_lastSplit != widget.split ||
          _lastRightCount != widget.rightCount ||
          _lastSplitSpacing != widget.splitSpacing) {
        await ch.invokeMethod('setLayout', {
          'split': widget.split,
          'rightCount': widget.rightCount,
          'splitSpacing': widget.splitSpacing,
          'selectedIndex': widget.currentIndex,
          'splitRightAsButton': widget.splitRightAsButton,
        });
        _lastSplit = widget.split;
        _lastRightCount = widget.rightCount;
        _lastSplitSpacing = widget.splitSpacing;
        _lastSplitRightAsButton = widget.splitRightAsButton;
        _requestIntrinsicSize();
      }

      // Behavioral update only — no tab bar recreation needed
      if (_lastSplitRightAsButton != widget.splitRightAsButton) {
        await ch.invokeMethod('setSplitRightAsButton', {
          'value': widget.splitRightAsButton,
        });
        _lastSplitRightAsButton = widget.splitRightAsButton;
      }

      // Label style sync
      final labelStyleEncoded = encodeTextStyle(widget.labelStyle, context);
      final activeLabelStyleEncoded = encodeTextStyle(
        widget.activeLabelStyle,
        context,
      );
      if (_lastLabelStyle != labelStyleEncoded) {
        await ch.invokeMethod('setLabelStyle', labelStyleEncoded);
        _lastLabelStyle = labelStyleEncoded;
      }
      if (_lastActiveLabelStyle != activeLabelStyleEncoded) {
        await ch.invokeMethod('setActiveLabelStyle', activeLabelStyleEncoded);
        _lastActiveLabelStyle = activeLabelStyleEncoded;
      }
      await _syncCenterActionVerticalOffset(ch);
    } catch (e) {
      // Ignore MissingPluginException during hot reload or view recreation
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBrightnessIfNeeded();
    _syncPropsToNativeIfNeeded();
  }

  Future<void> _syncBrightnessIfNeeded() async {
    final ch = _channel;
    if (ch == null) return;
    final isDark = _isDark;
    if (_lastIsDark != isDark) {
      try {
        await ch.invokeMethod('setBrightness', {'isDark': isDark});
        _lastIsDark = isDark;
      } catch (e) {
        // Ignore MissingPluginException during hot reload or view recreation
      }
    }
  }

  void _cacheItems() {
    _lastLabels = widget.items.map((e) => e.label ?? '').toList();
    _lastSymbols = widget.items
        .map((e) => e.icon?.toMap()['iconName'] as String? ?? '')
        .toList();
    _lastActiveSymbols = widget.items
        .map(
          (e) => (e.activeIcon ?? e.icon)?.toMap()['iconName'] as String? ?? '',
        )
        .toList();
    _lastBadges = widget.items.map((e) => e.badge).toList();
    _lastBadgeColors = widget.items
        .map((e) => resolveColorToArgb(e.badgeColor, context))
        .toList();
    _lastItems = List.of(widget.items);
  }

  Future<void> _requestIntrinsicSize() async {
    if (widget.height != null) return;
    final ch = _channel;
    if (ch == null) return;
    try {
      final size = await ch.invokeMethod<Map>('getIntrinsicSize');
      final h = (size?['height'] as num?)?.toDouble();
      final w = (size?['width'] as num?)?.toDouble();
      if (!mounted) return;
      setState(() {
        if (h != null && h > 0) _intrinsicHeight = h;
        if (w != null && w > 0) _intrinsicWidth = w;
      });
    } catch (_) {}
  }

  /// Builds the Flutter fallback for non-iOS 26+ platforms.
  /// Includes search functionality when searchItem is provided.
  Widget _buildFlutterFallback(BuildContext context) {
    final tintColor = widget.tint ?? ThemeHelper.getPrimaryColor(context);
    final style = widget.searchItem?.style ?? const CNTabBarSearchStyle();

    // If no search item, just return a tab bar
    if (!_hasSearch) {
      final barItems = [
        for (final item in widget.items)
          BottomNavigationBarItem(
            icon: _buildTabIcon(item, isActive: false),
            activeIcon: _buildTabIcon(item, isActive: true),
            label: item.label,
          ),
      ];
      return SizedBox(
        height: widget.height,
        child: CupertinoTabBar(
          items: barItems,
          currentIndex: widget.currentIndex,
          onTap: widget.onTap,
          backgroundColor: widget.backgroundColor,
          inactiveColor:
              widget.labelStyle?.color ?? CupertinoColors.inactiveGray,
          activeColor: widget.activeLabelStyle?.color ?? tintColor,
        ),
      );
    }

    // With search: build a custom layout that mimics iOS 26 behavior
    final buttonSize = style.buttonSize ?? 44.0;
    final iconSize = style.iconSize ?? 20.0;
    final spacing = style.spacing ?? 12.0;
    final contentPadding = style.contentPadding ??
        const EdgeInsets.symmetric(horizontal: 16, vertical: 8);

    return Container(
      height: widget.height ?? 50,
      padding: contentPadding,
      child: Row(
        children: [
          // Left side: Tab items or collapsed indicator
          Expanded(
            child: AnimatedSwitcher(
              duration:
                  style.animationDuration ?? const Duration(milliseconds: 400),
              child: _isSearchActive
                  ? _buildCollapsedTabIndicator(
                      context,
                      tintColor,
                      buttonSize,
                      iconSize,
                      style,
                    )
                  : _buildTabItems(context, tintColor),
            ),
          ),
          SizedBox(width: spacing),
          // Right side: Search button or expanded search bar
          AnimatedSwitcher(
            duration:
                style.animationDuration ?? const Duration(milliseconds: 400),
            child: _isSearchActive
                ? _buildExpandedSearchBar(context, tintColor, style)
                : _buildSearchButton(
                    context,
                    tintColor,
                    buttonSize,
                    iconSize,
                    style,
                  ),
          ),
        ],
      ),
    );
  }

  /// Old method kept for Flutter fallback compatibility
  Widget _buildCollapsedTabIndicator(
    BuildContext context,
    Color tintColor,
    double buttonSize,
    double iconSize,
    CNTabBarSearchStyle style,
  ) {
    final collapsedIcon = style.collapsedTabIcon?.name ??
        widget.items.first.icon?.toMap()['iconName'] as String? ??
        'square.grid.2x2';

    return GestureDetector(
      onTap: () {
        // Unfocus and close keyboard first
        _searchFocusNode?.unfocus();
        setState(() => _isSearchActive = false);
        widget.searchItem?.onSearchActiveChanged?.call(false);
        widget.searchController?.updateFromNative(isActive: false);
        // Notify native iOS to deactivate search
        _channel?.invokeMethod('deactivateSearch');
      },
      child: Container(
        width: buttonSize,
        height: buttonSize,
        decoration: BoxDecoration(
          color: CupertinoColors.systemGrey6.resolveFrom(context),
          borderRadius: BorderRadius.circular(buttonSize / 2),
        ),
        child: CNIconView(
          symbol: CNSymbol(collapsedIcon),
          size: iconSize,
          color: style.activeIconColor ?? tintColor,
        ),
      ),
    );
  }

  Widget _buildTabItems(BuildContext context, Color tintColor) {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey6.resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < widget.items.length; i++)
            GestureDetector(
              onTap: () => widget.onTap(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: FittedBox(
                        child: _buildTabIcon(
                          widget.items[i],
                          isActive: widget.currentIndex == i,
                        ),
                      ),
                    ),
                    if (widget.items[i].label != null &&
                        widget.items[i].label!.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Text(
                        widget.items[i].label!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: widget.currentIndex == i
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: widget.currentIndex == i
                              ? tintColor
                              : CupertinoColors.inactiveGray,
                        ).merge(
                          widget.currentIndex == i
                              ? widget.activeLabelStyle
                              : widget.labelStyle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchButton(
    BuildContext context,
    Color tintColor,
    double buttonSize,
    double iconSize,
    CNTabBarSearchStyle style,
  ) {
    final searchSymbol = widget.searchItem?.icon?.name ?? 'magnifyingglass';
    final autoActivate =
        widget.searchItem?.automaticallyActivatesSearch ?? true;

    return GestureDetector(
      onTap: () {
        setState(() => _isSearchActive = true);
        widget.searchItem?.onSearchActiveChanged?.call(true);
        widget.searchController?.updateFromNative(isActive: true);
        // Auto-focus search field if enabled
        if (autoActivate) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _searchFocusNode?.requestFocus();
          });
        }
      },
      child: Container(
        width: buttonSize,
        height: buttonSize,
        decoration: BoxDecoration(
          color: CupertinoColors.systemGrey6.resolveFrom(context),
          borderRadius: BorderRadius.circular(buttonSize / 2),
        ),
        child: CNIconView(
          symbol: CNSymbol(searchSymbol),
          size: iconSize,
          color: style.iconColor ?? CupertinoColors.secondaryLabel,
        ),
      ),
    );
  }

  Widget _buildExpandedSearchBar(
    BuildContext context,
    Color tintColor,
    CNTabBarSearchStyle style,
  ) {
    final searchSymbol = widget.searchItem?.icon?.name ?? 'magnifyingglass';
    final padding = style.searchBarPadding ??
        const EdgeInsets.symmetric(horizontal: 12, vertical: 8);

    return Expanded(
      child: Container(
        height: style.searchBarHeight ?? 36,
        decoration: BoxDecoration(
          color: style.searchBarBackgroundColor ??
              CupertinoColors.systemGrey6.resolveFrom(context),
          borderRadius: BorderRadius.circular(
            style.searchBarBorderRadius ?? (style.searchBarHeight ?? 36) / 2,
          ),
        ),
        padding: padding,
        child: Row(
          children: [
            CNIconView(
              symbol: CNSymbol(searchSymbol),
              size: (style.iconSize ?? 20) * 0.8,
              color: style.searchBarPlaceholderColor ??
                  CupertinoColors.secondaryLabel,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CupertinoTextField.borderless(
                focusNode: _searchFocusNode,
                autofocus: false, // Never auto-focus - we control this manually
                placeholder: widget.searchItem?.placeholder ?? 'Search',
                placeholderStyle: TextStyle(
                  color: style.searchBarPlaceholderColor ??
                      CupertinoColors.secondaryLabel,
                ),
                style: TextStyle(
                  color: style.searchBarTextColor ?? CupertinoColors.label,
                ),
                onChanged: (text) {
                  setState(() => _searchText = text);
                  widget.searchItem?.onSearchChanged?.call(text);
                  widget.searchController?.updateFromNative(text: text);
                },
                onSubmitted: (text) {
                  widget.searchItem?.onSearchSubmit?.call(text);
                },
              ),
            ),
            if (style.showClearButton && _searchText.isNotEmpty)
              GestureDetector(
                onTap: () {
                  setState(() => _searchText = '');
                  widget.searchItem?.onSearchChanged?.call('');
                  widget.searchController?.updateFromNative(text: '');
                },
                child: Icon(
                  CupertinoIcons.xmark_circle_fill,
                  size: (style.iconSize ?? 20) * 0.8,
                  color:
                      style.clearButtonColor ?? CupertinoColors.secondaryLabel,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Builds an icon widget for the tab bar fallback.
  Widget _buildTabIcon(CNTabBarItem item, {required bool isActive}) {
    final asset = (isActive ? item.activeIcon : null) ?? item.icon;
    if (asset == null) {
      return const Icon(CupertinoIcons.circle, size: 25.0);
    }
    return CNIconView(imageAsset: asset, size: asset.size.width);
  }
}
