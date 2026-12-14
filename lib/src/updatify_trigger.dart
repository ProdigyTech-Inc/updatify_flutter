import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:updatify_flutter/src/material_localizations_fallback.dart';
import 'package:updatify_flutter/src/updatify_prefs.dart';
import 'package:updatify_flutter/src/updatify_widget.dart';

/// Preset colors for the default ping indicator.
///
/// Each is a plain [Color], so pass one directly to [UpdatifyTrigger.pingColor]
/// (e.g. `PingColor.green`) or supply any custom [Color] instead.
abstract final class PingColor {
  static const Color red = Color(0xFFEF4444);
  static const Color yellow = Color(0xFFEAB308);
  static const Color green = Color(0xFF22C55E);
  static const Color blue = Color(0xFF3B82F6);
}

/// Builds the trigger's visible control.
///
/// [hasNewUpdates] is `true` when posts exist that are newer than the last time
/// the updates dialog was opened, letting you render a ping/badge. Wire
/// [openUpdates] to the control's tap handler to show the updates dialog.
typedef UpdatifyTriggerBuilder = Widget Function(
  BuildContext context,
  bool hasNewUpdates,
  VoidCallback openUpdates,
);

/// A tappable control that opens the Updatify updates dialog and signals when
/// unseen updates are available.
///
/// It encapsulates the [showUpdatifyDialog] call (and forwards all of its
/// customization) while checking, on build, whether posts newer than the last
/// opened time exist. Use [builder] to render your own icon/button and surface
/// the "new updates" state however you like; when omitted a bell [IconButton]
/// with a small badge dot is shown.
///
/// ```dart
/// UpdatifyTrigger(
///   projectId: '...',
///   borderRadius: BorderRadius.circular(8),
///   builder: (context, hasNewUpdates, openUpdates) => IconButton(
///     onPressed: openUpdates,
///     icon: Badge(
///       isLabelVisible: hasNewUpdates,
///       child: const Icon(Icons.notifications_outlined),
///     ),
///   ),
/// )
/// ```
class UpdatifyTrigger extends StatefulWidget {
  /// Creates an [UpdatifyTrigger].
  ///
  /// The [projectId] parameter is required. All remaining parameters mirror
  /// [showUpdatifyDialog] and are forwarded to it when the dialog opens.
  const UpdatifyTrigger({
    required this.projectId,
    this.audiences,
    this.builder,
    this.checkInterval,
    this.alwaysShowIndicator = false,
    this.pingColor = PingColor.red,
    this.popupType = UpdatifyPopupType.modal,
    this.service,
    this.itemDecoration = const UpdatifyPostDecoration(),
    this.itemBuilder,
    this.dividerBuilder,
    this.controller,
    this.reverse = false,
    this.physics,
    this.backgroundColor,
    this.elevation,
    this.shape,
    this.borderRadius,
    this.insetPadding,
    this.semanticLabel,
    this.barrierDismissible = true,
    this.barrierColor,
    this.barrierLabel,
    this.useRootNavigator = true,
    this.title,
    this.titleStyle,
    this.titlePadding,
    this.titleDecoration,
    this.showCloseButton = true,
    this.closeButtonColor,
    this.closeButtonStyle,
    this.contentPadding,
    this.contentMargin,
    this.width,
    this.enablePostViewTracking = true,
    this.voteBuilder,
    super.key,
  }) : assert(
          checkInterval == null || checkInterval > Duration.zero,
          'checkInterval must be greater than zero.',
        );

  /// The unique identifier of the Updatify project.
  final String projectId;

  /// Audience slugs or ids to filter by. Applies to both the "new updates"
  /// indicator and the popup, so the indicator only lights up for updates this
  /// viewer will actually see. See [UpdatifyWidget.audiences].
  final List<String>? audiences;

  /// Builds the visible control. When omitted a bell [IconButton] with a badge
  /// dot (shown while [UpdatifyTriggerBuilder]'s `hasNewUpdates` is `true`) is
  /// used.
  final UpdatifyTriggerBuilder? builder;

  /// How often to re-check for new updates while this trigger is mounted, so
  /// the indicator lights up for releases published mid-session.
  ///
  /// Defaults to `null`, which checks once per mount (plus after every open).
  /// Must be greater than zero. Checks pause while the app is backgrounded,
  /// resume with an immediate catch-up, and stop once the indicator is lit,
  /// since only opening the popup clears it.
  final Duration? checkInterval;

  /// When `true`, the "new updates" indicator is always shown, regardless of
  /// whether newer posts actually exist. Useful for previewing the indicator
  /// during development.
  final bool alwaysShowIndicator;

  /// Color of the default ping indicator. Defaults to [PingColor.red]; pass a
  /// [PingColor] preset or any custom [Color]. Ignored when a [builder] renders
  /// a custom control.
  final Color pingColor;

  /// Whether opening the trigger shows a modal dialog or a bottom sheet.
  /// Defaults to [UpdatifyPopupType.modal].
  final UpdatifyPopupType popupType;

  /// Optional service used to fetch posts and open the dialog.
  ///
  /// When omitted, the widget creates and owns its own [UpdatifyService].
  final UpdatifyService? service;

  /// Decoration configuration for each post in the dialog.
  final UpdatifyPostDecoration itemDecoration;

  /// Optional custom builder to create a widget for each post.
  final Widget Function(BuildContext, UpdatifyPost)? itemBuilder;

  /// Optional builder for the divider between posts.
  final WidgetBuilder? dividerBuilder;

  /// Optional controller for the dialog list view scrolling.
  final ScrollController? controller;

  /// If true, the list is displayed in reverse order.
  final bool reverse;

  /// Optional scroll physics for the dialog list view.
  final ScrollPhysics? physics;

  /// Background color of the dialog.
  final Color? backgroundColor;

  /// Elevation (shadow) value of the dialog.
  final double? elevation;

  /// Shape border of the dialog.
  final ShapeBorder? shape;

  /// Convenience for rounding the dialog corners. Ignored if [shape] is
  /// provided.
  final BorderRadiusGeometry? borderRadius;

  /// Padding around the dialog inset.
  final EdgeInsets? insetPadding;

  /// Semantic label for the dialog, for accessibility purposes.
  final String? semanticLabel;

  /// Indicates if tapping outside dismisses the dialog.
  final bool barrierDismissible;

  /// Color for the modal barrier.
  final Color? barrierColor;

  /// Semantic label for the modal barrier.
  final String? barrierLabel;

  /// Whether the popup is pushed onto the root navigator so it covers the whole
  /// app rather than an enclosing nested navigator. Defaults to `true`.
  final bool useRootNavigator;

  /// Title text for the dialog.
  final String? title;

  /// Text style for the dialog title.
  final TextStyle? titleStyle;

  /// Padding for the dialog title container.
  final EdgeInsetsGeometry? titlePadding;

  /// Decoration for the dialog title container.
  final Decoration? titleDecoration;

  /// Determines whether a close button is displayed in the dialog.
  final bool showCloseButton;

  /// Color of the dialog close button.
  final Color? closeButtonColor;

  /// Style for the dialog close button.
  final ButtonStyle? closeButtonStyle;

  /// Padding inside the content area of the dialog.
  final EdgeInsetsGeometry? contentPadding;

  /// Margin around the content area of the dialog.
  final EdgeInsetsGeometry? contentMargin;

  /// Width of the dialog content.
  final double? width;

  /// Whether to report a view for each post the first time it appears.
  final bool enablePostViewTracking;

  /// Optional custom builder for a post's vote control. See
  /// [UpdatifyWidget.voteBuilder].
  final UpdatifyVoteBuilder? voteBuilder;

  /// Clears the stored last-opened time for [projectId] so a freshly built
  /// [UpdatifyTrigger] treats all current updates as unseen and shows the
  /// indicator again. Handy for demos and tests.
  static Future<void> resetLastViewed(String projectId) =>
      UpdatifyPrefs.clearLastOpened(projectId);

  @override
  State<UpdatifyTrigger> createState() => _UpdatifyTriggerState();
}

class _UpdatifyTriggerState extends State<UpdatifyTrigger>
    with WidgetsBindingObserver {
  late UpdatifyService _service;

  bool _hasNewUpdates = false;

  /// Drives [UpdatifyTrigger.checkInterval]; `null` when checks are one-shot or
  /// while the app is backgrounded.
  Timer? _timer;

  /// Whether a check is currently awaiting a response.
  bool _checking = false;

  /// Incremented per check so a slow response cannot overwrite a newer result.
  int _checkGeneration = 0;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? UpdatifyService();
    WidgetsBinding.instance.addObserver(this);
    _check();
    _restartTimer();
  }

  @override
  void didUpdateWidget(UpdatifyTrigger oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      if (oldWidget.service == null) _service.dispose();
      _service = widget.service ?? UpdatifyService();
      _check();
    } else if (oldWidget.projectId != widget.projectId ||
        !listEquals(oldWidget.audiences, widget.audiences)) {
      _check();
    }
    if (oldWidget.checkInterval != widget.checkInterval) _restartTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (widget.checkInterval == null) return;
    if (state == AppLifecycleState.resumed) {
      // A backgrounded app misses ticks, so catch up before resuming the cycle.
      _check();
      _restartTimer();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// Starts (or stops, when [UpdatifyTrigger.checkInterval] is `null`) the
  /// periodic check, discarding any timer already running.
  void _restartTimer() {
    _timer?.cancel();
    final interval = widget.checkInterval;
    _timer = interval == null ? null : Timer.periodic(interval, _onTick);
  }

  void _onTick(Timer _) {
    // Only opening the popup clears the indicator, and that re-checks on its
    // own, so polling while it is lit would spend requests to learn nothing.
    if (_hasNewUpdates || _checking) return;
    _check();
  }

  /// Asks the API how many updates exist since this project was last opened and
  /// toggles the indicator accordingly.
  ///
  /// Runs asynchronously; the indicator appears once the count comes back. When
  /// never opened, counts from the epoch so any existing update lights it up.
  /// Best-effort: a failure leaves the indicator off rather than surfacing an
  /// error. Concurrent checks resolve to whichever was issued last, since that
  /// one read the freshest last-opened time.
  Future<void> _check() async {
    final generation = ++_checkGeneration;
    _checking = true;
    var hasNew = false;
    try {
      final since = await UpdatifyPrefs.lastOpened(widget.projectId) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final count = await _service.countUpdatesSince(
        widget.projectId,
        since,
        audiences: widget.audiences,
      );
      hasNew = count > 0;
    } catch (_) {
      hasNew = false;
    } finally {
      if (generation == _checkGeneration) _checking = false;
    }
    if (mounted && generation == _checkGeneration) {
      setState(() => _hasNewUpdates = hasNew);
    }
  }

  /// Opens the popup from [context], which comes from inside this widget's
  /// [MaterialLocalizationsFallback] so the popup can rely on Flutter's
  /// [MaterialLocalizations] being resolvable.
  Future<void> _openUpdates(BuildContext context) async {
    // Reuse this widget's service so the popup shares one HTTP client; passing
    // it means the popup treats it as caller-owned and won't dispose it out
    // from under us.
    switch (widget.popupType) {
      case UpdatifyPopupType.bottomSheet:
        await showUpdatifyBottomSheet(
          context,
          projectId: widget.projectId,
          audiences: widget.audiences,
          service: _service,
          itemDecoration: widget.itemDecoration,
          itemBuilder: widget.itemBuilder,
          dividerBuilder: widget.dividerBuilder,
          controller: widget.controller,
          reverse: widget.reverse,
          physics: widget.physics,
          backgroundColor: widget.backgroundColor,
          elevation: widget.elevation,
          barrierColor: widget.barrierColor,
          borderRadius: widget.borderRadius,
          useRootNavigator: widget.useRootNavigator,
          title: widget.title,
          titleStyle: widget.titleStyle,
          titlePadding: widget.titlePadding,
          titleDecoration: widget.titleDecoration,
          showCloseButton: widget.showCloseButton,
          closeButtonColor: widget.closeButtonColor,
          closeButtonStyle: widget.closeButtonStyle,
          contentPadding: widget.contentPadding,
          enablePostViewTracking: widget.enablePostViewTracking,
          voteBuilder: widget.voteBuilder,
        );
      case UpdatifyPopupType.modal:
        await showUpdatifyDialog(
          context,
          projectId: widget.projectId,
          audiences: widget.audiences,
          service: _service,
          itemDecoration: widget.itemDecoration,
          itemBuilder: widget.itemBuilder,
          dividerBuilder: widget.dividerBuilder,
          controller: widget.controller,
          reverse: widget.reverse,
          physics: widget.physics,
          backgroundColor: widget.backgroundColor,
          elevation: widget.elevation,
          shape: widget.shape,
          borderRadius: widget.borderRadius,
          insetPadding: widget.insetPadding,
          semanticLabel: widget.semanticLabel,
          barrierDismissible: widget.barrierDismissible,
          barrierColor: widget.barrierColor,
          barrierLabel: widget.barrierLabel,
          useRootNavigator: widget.useRootNavigator,
          title: widget.title,
          titleStyle: widget.titleStyle,
          titlePadding: widget.titlePadding,
          titleDecoration: widget.titleDecoration,
          showCloseButton: widget.showCloseButton,
          closeButtonColor: widget.closeButtonColor,
          closeButtonStyle: widget.closeButtonStyle,
          contentPadding: widget.contentPadding,
          contentMargin: widget.contentMargin,
          width: widget.width,
          enablePostViewTracking: widget.enablePostViewTracking,
          voteBuilder: widget.voteBuilder,
        );
    }
    // Opening stamps a fresh last-opened time; re-check so the "new updates"
    // indicator clears once it has been seen.
    await _check();
  }

  @override
  Widget build(BuildContext context) {
    final builder = widget.builder ?? _defaultBuilder;
    final hasNewUpdates = widget.alwaysShowIndicator || _hasNewUpdates;
    return MaterialLocalizationsFallback(
      child: Builder(
        builder: (context) => builder(
          context,
          hasNewUpdates,
          () => _openUpdates(context),
        ),
      ),
    );
  }

  Widget _defaultBuilder(
    BuildContext context,
    bool hasNewUpdates,
    VoidCallback openUpdates,
  ) {
    return IconButton(
      onPressed: openUpdates,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_outlined),
          if (hasNewUpdates)
            Positioned(
              top: -1,
              right: -1,
              child: _PingDot(color: widget.pingColor),
            ),
        ],
      ),
    );
  }
}

/// A small solid dot with a repeating expanding/fading ring behind it, used as
/// the default "new updates" indicator.
class _PingDot extends StatefulWidget {
  const _PingDot({required this.color});

  final Color color;

  @override
  State<_PingDot> createState() => _PingDotState();
}

class _PingDotState extends State<_PingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  static const _size = 8.0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dot = SizedBox(
      width: _size,
      height: _size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            return Opacity(
              opacity: (1 - t) * 0.75,
              child: Transform.scale(scale: 1 + t * 1.5, child: child),
            );
          },
          child: dot,
        ),
        dot,
      ],
    );
  }
}
