import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:updatify_flutter/src/updatify_prefs.dart';
import 'package:updatify_flutter/updatify_flutter.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// A single update, created at a fixed time, plus whatever [config] the project
/// reports. [onRequest] observes every call.
String _updatesJson({
  required Map<String, dynamic> config,
  String createdAt = '2026-01-01T00:00:00Z',
}) =>
    jsonEncode(<String, dynamic>{
      'data': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': '1',
          'post_type': 'update',
          'created_at': createdAt,
          'title': 'Fresh release',
          'body': '<p>Notes</p>',
        },
      ],
      'config': config,
    });

UpdatifyService _serviceReturning(String body, {int status = 200}) =>
    UpdatifyService(
      client: MockClient((_) async => http.Response(body, status)),
    );

/// The record key holding the newest update a device has been shown.
const _lastSeenKey = 'updatify.last_seen_update.p1';

/// A device that was last shown some earlier release.
void _seedPreviousRecord([String updateId = 'older-release']) =>
    SharedPreferences.setMockInitialValues({_lastSeenKey: updateId});

void main() {
  final tempDir = Directory.systemTemp.createTempSync('updatify_auto_show');

  setUp(() {
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => tempDir.path,
        );
    SharedPreferences.setMockInitialValues({});
  });

  tearDownAll(() => tempDir.deleteSync(recursive: true));

  group('shouldAutoShowUpdatify', () {
    test('is false when the project has not enabled it', () async {
      _seedPreviousRecord();
      final service = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'auto_show_enabled': false}),
      );
      expect(await shouldAutoShowUpdatify('p1', service: service), isFalse);
    });

    test('is false when the server omits the field', () async {
      _seedPreviousRecord();
      final service = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'voting_enabled': true}),
      );
      expect(await shouldAutoShowUpdatify('p1', service: service), isFalse);
    });

    test('is true when enabled and the newest update differs from the record',
        () async {
      _seedPreviousRecord();
      final service = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'auto_show_enabled': true}),
      );
      expect(await shouldAutoShowUpdatify('p1', service: service), isTrue);
    });

    test('is false when the record already names the newest update', () async {
      _seedPreviousRecord('1');
      final service = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'auto_show_enabled': true}),
      );
      expect(await shouldAutoShowUpdatify('p1', service: service), isFalse);
    });

    test('is false, and records nothing, until the viewer opens the updates',
        () async {
      final service = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'auto_show_enabled': true}),
      );

      expect(
        await shouldAutoShowUpdatify('p1', service: service),
        isFalse,
        reason: 'the popup must not introduce itself uninvited',
      );
      expect(
        await UpdatifyPrefs.lastSeenUpdateId('p1'),
        isNull,
        reason: 'checking must not count as having seen the updates',
      );

      // Still quiet however many times the app launches.
      expect(await shouldAutoShowUpdatify('p1', service: service), isFalse);
      expect(await shouldAutoShowUpdatify('p1', service: service), isFalse);
    });

    test('leaves the record alone while the setting is off', () async {
      _seedPreviousRecord();
      final service = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'auto_show_enabled': false}),
      );

      expect(await shouldAutoShowUpdatify('p1', service: service), isFalse);
      expect(
        await UpdatifyPrefs.lastSeenUpdateId('p1'),
        'older-release',
        reason: 'enabling the setting later should still announce the release',
      );
    });

    test('ignores response order when picking the newest update', () async {
      _seedPreviousRecord('old');
      final service = _serviceReturning(
        jsonEncode(<String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'old',
              'post_type': 'update',
              'created_at': '2026-01-01T00:00:00Z',
              'title': 'Older',
            },
            <String, dynamic>{
              'id': 'new',
              'post_type': 'update',
              'created_at': '2026-06-01T00:00:00Z',
              'title': 'Newer',
            },
          ],
          'config': <String, dynamic>{'auto_show_enabled': true},
        }),
      );

      expect(await shouldAutoShowUpdatify('p1', service: service), isTrue);
    });

    test('is false, not thrown, when the request fails', () async {
      final service = _serviceReturning('nope', status: 500);
      expect(await shouldAutoShowUpdatify('p1', service: service), isFalse);
    });

    test('is false, not thrown, when the transport errors', () async {
      final service = UpdatifyService(
        client: MockClient((_) async => throw const SocketException('offline')),
      );
      expect(await shouldAutoShowUpdatify('p1', service: service), isFalse);
    });

    test('is false, not thrown, on a malformed response', () async {
      final service = _serviceReturning('{"data": "not a list"}');
      expect(await shouldAutoShowUpdatify('p1', service: service), isFalse);
    });
  });

  group('maybeShowUpdatifyPopup', () {
    Future<bool> pumpAndCall(
      WidgetTester tester,
      UpdatifyService service, {
      UpdatifyPopupType popupType = UpdatifyPopupType.modal,
    }) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ctx = context;
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ),
      );
      final opened = maybeShowUpdatifyPopup(
        ctx,
        projectId: 'p1',
        service: service,
        popupType: popupType,
      );
      await tester.pumpAndSettle();
      return opened;
    }

    testWidgets('opens the popup when the project enables it', (tester) async {
      _seedPreviousRecord();
      final service = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'auto_show_enabled': true}),
      );

      expect(await pumpAndCall(tester, service), isTrue);
      expect(find.text('Fresh release'), findsOneWidget);
    });

    testWidgets('opens a bottom sheet when asked to', (tester) async {
      _seedPreviousRecord();
      final service = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'auto_show_enabled': true}),
      );

      expect(
        await pumpAndCall(
          tester,
          service,
          popupType: UpdatifyPopupType.bottomSheet,
        ),
        isTrue,
      );
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('stays out of the way when the project disables it',
        (tester) async {
      _seedPreviousRecord();
      final service = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'auto_show_enabled': false}),
      );

      expect(await pumpAndCall(tester, service), isFalse);
      expect(find.text('Fresh release'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('leaves the app running when the check fails', (tester) async {
      _seedPreviousRecord();
      final service = _serviceReturning('boom', status: 503);

      expect(await pumpAndCall(tester, service), isFalse);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('starts announcing only after the viewer opens it once',
        (tester) async {
      const older = '''
{
  "data": [
    {"id":"v1","post_type":"update","created_at":"2026-01-01T00:00:00Z","title":"Old release"}
  ],
  "config": {"auto_show_enabled": true}
}
''';
      final firstRelease = _serviceReturning(older);

      // Never opened: no popup, however long the app is used.
      expect(await shouldAutoShowUpdatify('p1', service: firstRelease), isFalse);

      // The viewer opens the updates themselves, which records what they saw.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdatifyWidget(projectId: 'p1', service: firstRelease),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Old release'), findsOneWidget);
      expect(await UpdatifyPrefs.lastSeenUpdateId('p1'), 'v1');

      // Nothing new yet.
      expect(await shouldAutoShowUpdatify('p1', service: firstRelease), isFalse);

      // A newer release now warrants the popup.
      final nextRelease = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'auto_show_enabled': true}),
      );
      expect(await shouldAutoShowUpdatify('p1', service: nextRelease), isTrue);
    });

    testWidgets('records the shown update so it does not repeat',
        (tester) async {
      _seedPreviousRecord();
      final service = _serviceReturning(
        _updatesJson(config: <String, dynamic>{'auto_show_enabled': true}),
      );

      expect(await pumpAndCall(tester, service), isTrue);

      expect(await UpdatifyPrefs.lastSeenUpdateId('p1'), '1');
      expect(await shouldAutoShowUpdatify('p1', service: service), isFalse);
    });
  });
}
