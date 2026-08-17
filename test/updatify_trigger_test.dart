import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:updatify_flutter/updatify_flutter.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// The verbatim response captured from the live Updatify API for the example
/// project, reused for the dialog's post list.
final _updatesJson = File('test/fixtures/updates.json').readAsStringSync();

/// An [UpdatifyService] whose `updates_since` endpoint always reports [result]
/// unseen updates; `updates` returns the fixture and `track` is a no-op.
UpdatifyService _serviceReportingCount(int result) {
  return UpdatifyService(
    client: MockClient((request) async {
      if (request.url.path.endsWith('/updates_since')) {
        return http.Response(jsonEncode({'result': result}), 200);
      }
      if (request.url.path.endsWith('/updates')) {
        return http.Response(_updatesJson, 200);
      }
      return http.Response('', 200);
    }),
  );
}

/// An [UpdatifyService] that counts a single update created at epoch 1000, so
/// `updates_since?time=T` reports 1 while `T < 1000` and 0 afterwards. Opening
/// the dialog stamps the current time, which flips it to 0. Requests are
/// appended to [log].
UpdatifyService _timeAwareService(List<http.Request> log) {
  return UpdatifyService(
    client: MockClient((request) async {
      log.add(request);
      if (request.url.path.endsWith('/updates_since')) {
        final time = int.parse(request.url.queryParameters['time'] ?? '0');
        return http.Response(jsonEncode({'result': time < 1000 ? 1 : 0}), 200);
      }
      if (request.url.path.endsWith('/updates')) {
        return http.Response(_updatesJson, 200);
      }
      return http.Response('', 200);
    }),
  );
}

/// An [UpdatifyService] that reads the unseen count from [count] on every
/// request, so a test can change what the server reports mid-session. Every
/// request is appended to [log].
UpdatifyService _pollingService(int Function() count, List<http.Request> log) {
  return UpdatifyService(
    client: MockClient((request) async {
      log.add(request);
      if (request.url.path.endsWith('/updates_since')) {
        return http.Response(jsonEncode({'result': count()}), 200);
      }
      if (request.url.path.endsWith('/updates')) {
        return http.Response(_updatesJson, 200);
      }
      return http.Response('', 200);
    }),
  );
}

/// The number of `updates_since` checks recorded in [log].
int _checkCount(List<http.Request> log) =>
    log.where((r) => r.url.path.endsWith('/updates_since')).length;

/// Wraps [trigger] in a minimal app so it can be pumped.
Widget _app(Widget trigger) => MaterialApp(home: Scaffold(body: trigger));

/// Wraps [trigger] in an app that provides widgets localizations but not
/// Flutter's [MaterialLocalizations], the way an app rooted in a different copy
/// of the material library leaves them.
Widget _appWithoutMaterialLocalizations(Widget trigger) => WidgetsApp(
      color: const Color(0xFF000000),
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        DefaultWidgetsLocalizations.delegate,
      ],
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
          PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, __) => builder(context),
      ),
      home: Material(child: trigger),
    );

void main() {
  final tempDir = Directory.systemTemp.createTempSync('updatify_trigger_test');

  setUp(() {
    VisibilityDetectorController.instance.updateInterval = Duration.zero;

    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tempDir.path,
    );

    SharedPreferences.setMockInitialValues({});
  });

  tearDownAll(() => tempDir.deleteSync(recursive: true));

  testWidgets('signals new updates when unseen posts exist', (tester) async {
    late bool hasNewUpdates;
    await tester.pumpWidget(
      _app(
        UpdatifyTrigger(
          projectId: 'p1',
          service: _serviceReportingCount(3),
          builder: (context, hasNew, open) {
            hasNewUpdates = hasNew;
            return const Icon(Icons.notifications);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(hasNewUpdates, isTrue);
  });

  testWidgets('does not signal when there are no unseen posts',
      (tester) async {
    late bool hasNewUpdates;
    await tester.pumpWidget(
      _app(
        UpdatifyTrigger(
          projectId: 'p1',
          service: _serviceReportingCount(0),
          builder: (context, hasNew, open) {
            hasNewUpdates = hasNew;
            return const Icon(Icons.notifications);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(hasNewUpdates, isFalse);
  });

  testWidgets('alwaysShowIndicator forces the signal on', (tester) async {
    late bool hasNewUpdates;
    await tester.pumpWidget(
      _app(
        UpdatifyTrigger(
          projectId: 'p1',
          service: _serviceReportingCount(0),
          alwaysShowIndicator: true,
          builder: (context, hasNew, open) {
            hasNewUpdates = hasNew;
            return const Icon(Icons.notifications);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(hasNewUpdates, isTrue);
  });

  testWidgets('queries updates_since with the stored last-opened time',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'updatify.last_opened.p1': 1700000000,
    });
    final requests = <http.Request>[];

    await tester.pumpWidget(
      _app(
        UpdatifyTrigger(
          projectId: 'p1',
          service: _timeAwareService(requests),
          builder: (context, hasNew, open) => const Icon(Icons.notifications),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final since = requests.firstWhere(
      (r) => r.url.path.endsWith('/updates_since'),
    );
    expect(since.url.path, '/api/v1/projects/p1/updates_since');
    expect(since.url.queryParameters['time'], '1700000000');
  });

  testWidgets('opening the dialog clears the signal once seen',
      (tester) async {
    final states = <bool>[];
    final requests = <http.Request>[];

    await tester.pumpWidget(
      _app(
        UpdatifyTrigger(
          projectId: 'p1',
          service: _timeAwareService(requests),
          builder: (context, hasNew, open) {
            states.add(hasNew);
            return IconButton(
              onPressed: open,
              icon: const Icon(Icons.notifications),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(states.last, isTrue, reason: 'unseen updates before opening');

    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('v1.9.0'), findsOneWidget);

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(states.last, isFalse, reason: 'signal clears after viewing');
  });

  testWidgets('opens a bottom sheet when popupType is bottomSheet',
      (tester) async {
    await tester.pumpWidget(
      _app(
        UpdatifyTrigger(
          projectId: 'p1',
          popupType: UpdatifyPopupType.bottomSheet,
          service: _serviceReportingCount(1),
          builder: (context, hasNew, open) => IconButton(
            onPressed: open,
            icon: const Icon(Icons.notifications),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('v1.9.0'), findsOneWidget);
  });

  group('checkInterval', () {
    const interval = Duration(minutes: 5);

    testWidgets('checks only once per mount when omitted', (tester) async {
      final log = <http.Request>[];
      await tester.pumpWidget(
        _app(
          UpdatifyTrigger(
            projectId: 'p1',
            service: _pollingService(() => 0, log),
            builder: (context, hasNew, open) => const Icon(Icons.notifications),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_checkCount(log), 1);

      await tester.pump(const Duration(hours: 1));
      await tester.pumpAndSettle();
      expect(_checkCount(log), 1);
    });

    testWidgets('lights the indicator for a release published mid-session',
        (tester) async {
      final log = <http.Request>[];
      var count = 0;
      late bool hasNewUpdates;
      await tester.pumpWidget(
        _app(
          UpdatifyTrigger(
            projectId: 'p1',
            checkInterval: interval,
            service: _pollingService(() => count, log),
            builder: (context, hasNew, open) {
              hasNewUpdates = hasNew;
              return const Icon(Icons.notifications);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(hasNewUpdates, isFalse);
      expect(_checkCount(log), 1);

      // Nothing new yet: the tick fires but the indicator stays off.
      await tester.pump(interval);
      await tester.pumpAndSettle();
      expect(_checkCount(log), 2);
      expect(hasNewUpdates, isFalse);

      // A release lands, and the next tick picks it up.
      count = 1;
      await tester.pump(interval);
      await tester.pumpAndSettle();
      expect(_checkCount(log), 3);
      expect(hasNewUpdates, isTrue);
    });

    testWidgets('stops polling once the indicator is lit', (tester) async {
      final log = <http.Request>[];
      await tester.pumpWidget(
        _app(
          UpdatifyTrigger(
            projectId: 'p1',
            checkInterval: interval,
            service: _pollingService(() => 1, log),
            builder: (context, hasNew, open) => const Icon(Icons.notifications),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_checkCount(log), 1);

      await tester.pump(interval * 4);
      await tester.pumpAndSettle();
      expect(_checkCount(log), 1);
    });

    testWidgets('pauses while backgrounded and catches up on resume',
        (tester) async {
      final log = <http.Request>[];
      var count = 0;
      late bool hasNewUpdates;
      await tester.pumpWidget(
        _app(
          UpdatifyTrigger(
            projectId: 'p1',
            checkInterval: interval,
            service: _pollingService(() => count, log),
            builder: (context, hasNew, open) {
              hasNewUpdates = hasNew;
              return const Icon(Icons.notifications);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_checkCount(log), 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(interval * 3);
      await tester.pumpAndSettle();
      expect(_checkCount(log), 1, reason: 'no polling while backgrounded');

      count = 1;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(_checkCount(log), 2, reason: 'immediate catch-up on resume');
      expect(hasNewUpdates, isTrue);
    });

    testWidgets('a slow check cannot relight the indicator after opening',
        (tester) async {
      // Each check parks on a completer so the test controls the order in which
      // responses land.
      final pending = <Completer<int>>[];
      final service = UpdatifyService(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/updates_since')) {
            final completer = Completer<int>();
            pending.add(completer);
            return http.Response(
              jsonEncode({'result': await completer.future}),
              200,
            );
          }
          if (request.url.path.endsWith('/updates')) {
            return http.Response(_updatesJson, 200);
          }
          return http.Response('', 200);
        }),
      );

      late bool hasNewUpdates;
      await tester.pumpWidget(
        _app(
          UpdatifyTrigger(
            projectId: 'p1',
            checkInterval: interval,
            service: service,
            builder: (context, hasNew, open) {
              hasNewUpdates = hasNew;
              return IconButton(
                onPressed: open,
                icon: const Icon(Icons.notifications),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The mount check reports nothing unseen.
      pending[0].complete(0);
      await tester.pumpAndSettle();
      expect(hasNewUpdates, isFalse);

      // A tick starts a check that will report an unseen release, but its
      // response has not landed yet.
      await tester.pump(interval);
      await tester.pumpAndSettle();
      expect(pending, hasLength(2));

      // Meanwhile the user opens and closes the popup, which stamps a fresh
      // last-opened time and checks again.
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(pending, hasLength(3));
      pending[2].complete(0);
      await tester.pumpAndSettle();
      expect(hasNewUpdates, isFalse);

      // The stale in-flight response now lands. It read an older last-opened
      // time, so it must not relight what the user has already seen.
      pending[1].complete(1);
      await tester.pumpAndSettle();
      expect(hasNewUpdates, isFalse);
    });

    testWidgets('starts and stops polling as the interval changes',
        (tester) async {
      final log = <http.Request>[];
      // One service instance across pumps, so didUpdateWidget sees only the
      // interval change.
      final service = _pollingService(() => 0, log);
      Widget build(Duration? checkInterval) => _app(
            UpdatifyTrigger(
              projectId: 'p1',
              checkInterval: checkInterval,
              service: service,
              builder: (context, hasNew, open) =>
                  const Icon(Icons.notifications),
            ),
          );

      await tester.pumpWidget(build(null));
      await tester.pumpAndSettle();
      expect(_checkCount(log), 1);

      await tester.pumpWidget(build(interval));
      await tester.pump(interval);
      await tester.pumpAndSettle();
      expect(_checkCount(log), 2, reason: 'polling starts when set');

      await tester.pumpWidget(build(null));
      await tester.pump(interval * 3);
      await tester.pumpAndSettle();
      expect(_checkCount(log), 2, reason: 'polling stops when cleared');
    });
  });

  group('without the host app providing MaterialLocalizations', () {
    for (final popupType in UpdatifyPopupType.values) {
      testWidgets('opens the ${popupType.name} popup anyway', (tester) async {
        await tester.pumpWidget(
          _appWithoutMaterialLocalizations(
            UpdatifyTrigger(
              projectId: 'p1',
              popupType: popupType,
              service: _serviceReportingCount(1),
              builder: (context, hasNew, open) => IconButton(
                onPressed: open,
                icon: const Icon(Icons.notifications),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(IconButton));
        await tester.pumpAndSettle();

        // The posts render, and so does the close button, whose tooltip is
        // itself read from MaterialLocalizations.
        expect(find.textContaining('v1.9.0'), findsOneWidget);
        expect(find.byType(CloseButton), findsOneWidget);
      });
    }
  });

  testWidgets('resetLastViewed marks updates unseen again', (tester) async {
    late bool hasNewUpdates;
    Widget build(Key key) => _app(
          UpdatifyTrigger(
            key: key,
            projectId: 'p1',
            service: _timeAwareService([]),
            builder: (context, hasNew, open) {
              hasNewUpdates = hasNew;
              return IconButton(
                onPressed: open,
                icon: const Icon(Icons.notifications),
              );
            },
          ),
        );

    await tester.pumpWidget(build(const ValueKey('a')));
    await tester.pumpAndSettle();

    // View the updates so the signal clears.
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(hasNewUpdates, isFalse);

    // Reset, then rebuild the trigger from scratch: updates are unseen again.
    await UpdatifyTrigger.resetLastViewed('p1');
    await tester.pumpWidget(build(const ValueKey('b')));
    await tester.pumpAndSettle();

    expect(hasNewUpdates, isTrue);
  });
}
