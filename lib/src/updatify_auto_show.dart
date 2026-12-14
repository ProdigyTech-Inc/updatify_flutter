import 'package:flutter/widgets.dart';

import 'package:updatify_flutter/src/updatify_prefs.dart';
import 'package:updatify_flutter/src/updatify_widget.dart';

/// Whether the updates popup should open on its own right now.
///
/// True when the project's dashboard has [UpdatifyConfig.autoShowEnabled] set
/// and this device has previously been shown a different newest update.
///
/// The record only exists once the viewer has opened the updates themselves, so
/// the popup never introduces itself uninvited: a device that has never looked
/// at the updates is left alone. Viewing them through any route (the trigger, a
/// popup, an embedded [UpdatifyWidget]) writes the record, which also stops the
/// popup repeating what was just read.
///
/// Never throws: any failure (offline, timeout, bad response, unavailable
/// preferences) resolves to `false`, so a caller can await this during startup
/// without risking the app.
///
/// Pass [audiences] (slugs or ids) to consider only the updates aimed at those
/// audiences plus the updates meant for everyone, matching what the popup will
/// show. Pass [service] to reuse an existing client; otherwise a client is
/// created and disposed internally.
Future<bool> shouldAutoShowUpdatify(
  String projectId, {
  List<String>? audiences,
  UpdatifyService? service,
}) async {
  final client = service ?? UpdatifyService();
  try {
    final updates = await client.fetchUpdates(projectId, audiences: audiences);
    final newest = updates.posts.newest;
    if (newest == null) return false;
    final lastSeenId = await UpdatifyPrefs.lastSeenUpdateId(projectId);
    if (lastSeenId == null) return false;
    // The record is deliberately left alone while the setting is off, so
    // enabling it announces the current release once rather than nothing.
    if (!updates.config.autoShowEnabled) return false;
    return newest.id != lastSeenId;
  } catch (_) {
    return false;
  } finally {
    if (service == null) client.dispose();
  }
}

/// Opens the updates popup when [shouldAutoShowUpdatify] says it should.
///
/// Resolves to `true` once the popup has been presented; it does not wait for
/// the viewer to dismiss it.
///
/// Call it once after startup, for example from a post-frame callback on your
/// first screen:
///
/// ```dart
/// SchedulerBinding.instance.addPostFrameCallback((_) {
///   maybeShowUpdatifyPopup(context, projectId: projectId);
/// });
/// ```
///
/// Whether it opens at all is a dashboard setting, so a release can be announced
/// without shipping a client change. Opening marks the updates as seen, so the
/// popup appears once per release rather than on every launch.
///
/// Never throws, and awaiting it is optional: a failed check simply returns
/// `false` and leaves the app untouched. The popup is skipped if [context] is no
/// longer mounted by the time the check resolves.
///
/// Parameters mirror [showUpdatifyDialog] and [showUpdatifyBottomSheet] for the
/// options worth varying here; for anything else, gate your own
/// `show...` call on [shouldAutoShowUpdatify].
Future<bool> maybeShowUpdatifyPopup(
  BuildContext context, {
  required String projectId,
  List<String>? audiences,
  UpdatifyService? service,
  UpdatifyPopupType popupType = UpdatifyPopupType.modal,
  UpdatifyPostDecoration itemDecoration = const UpdatifyPostDecoration(),
  Widget Function(BuildContext, UpdatifyPost)? itemBuilder,
  String? title,
  TextStyle? titleStyle,
  Color? backgroundColor,
  Color? closeButtonColor,
  BorderRadiusGeometry? borderRadius,
  double? width,
  bool useRootNavigator = true,
  bool enablePostViewTracking = true,
  UpdatifyVoteBuilder? voteBuilder,
}) async {
  if (!await shouldAutoShowUpdatify(
    projectId,
    audiences: audiences,
    service: service,
  )) {
    return false;
  }
  if (!context.mounted) return false;

  final Future<void> popup;
  switch (popupType) {
    case UpdatifyPopupType.bottomSheet:
      popup = showUpdatifyBottomSheet(
        context,
        projectId: projectId,
        audiences: audiences,
        service: service,
        itemDecoration: itemDecoration,
        itemBuilder: itemBuilder,
        title: title,
        titleStyle: titleStyle,
        backgroundColor: backgroundColor,
        closeButtonColor: closeButtonColor,
        borderRadius: borderRadius,
        useRootNavigator: useRootNavigator,
        enablePostViewTracking: enablePostViewTracking,
        voteBuilder: voteBuilder,
      );
    case UpdatifyPopupType.modal:
      popup = showUpdatifyDialog(
        context,
        projectId: projectId,
        audiences: audiences,
        service: service,
        itemDecoration: itemDecoration,
        itemBuilder: itemBuilder,
        title: title,
        titleStyle: titleStyle,
        backgroundColor: backgroundColor,
        closeButtonColor: closeButtonColor,
        borderRadius: borderRadius,
        width: width,
        useRootNavigator: useRootNavigator,
        enablePostViewTracking: enablePostViewTracking,
        voteBuilder: voteBuilder,
      );
  }
  // Presenting the popup is the outcome; waiting for the viewer to dismiss it
  // would stall whatever startup sequence called this. Errors from the route are
  // dropped for the same reason a failed check is: the app keeps working.
  popup.ignore();
  return true;
}
