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

final _updatesJson = File('test/fixtures/updates.json').readAsStringSync();

/// A service that answers every endpoint and appends each request to [log].
UpdatifyService _loggingService(List<http.Request> log) {
  return UpdatifyService(
    client: MockClient((request) async {
      log.add(request);
      if (request.url.path.endsWith('/updates_since')) {
        return http.Response(jsonEncode({'result': 0}), 200);
      }
      if (request.url.path.endsWith('/updates')) {
        return http.Response(_updatesJson, 200);
      }
      return http.Response('', 200);
    }),
  );
}

Iterable<http.Request> _listings(List<http.Request> log) =>
    log.where((r) => r.url.path.endsWith('/updates'));

void main() {
  final tempDir = Directory.systemTemp.createTempSync('updatify_audiences');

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

  group('UpdatifyService', () {
    test('omits the audience parameter when none is given', () async {
      final log = <http.Request>[];
      final service = _loggingService(log);

      await service.fetchUpdates('p1');
      await service.fetchUpdates('p1', audiences: const []);
      await service.fetchUpdates('p1', audiences: const ['', '  ']);

      for (final request in log) {
        expect(request.url.queryParameters.containsKey('audience'), isFalse);
      }
    });

    test('sends audiences comma separated', () async {
      final log = <http.Request>[];
      await _loggingService(log)
          .fetchUpdates('p1', audiences: const ['beta', ' enterprise ']);

      expect(log.single.url.path, '/api/v1/projects/p1/updates');
      expect(log.single.url.queryParameters['audience'], 'beta,enterprise');
    });

    test('filters the unseen count by audience too', () async {
      final log = <http.Request>[];
      await _loggingService(log).countUpdatesSince(
        'p1',
        DateTime.fromMillisecondsSinceEpoch(5000),
        audiences: const ['beta'],
      );

      expect(log.single.url.queryParameters, {'time': '5', 'audience': 'beta'});
    });
  });

  group('UpdatifyPost.audiences', () {
    test('parses the audiences a post is aimed at', () {
      final post = UpdatifyPost.fromJson({
        'id': '1',
        'title': 'Beta only',
        'created_at': '2026-01-01T00:00:00Z',
        'audiences': [
          {
            'id': 'a1',
            'name': 'Beta',
            'slug': 'beta',
            'color': '#6366F1',
          },
        ],
      });

      expect(post.audiences, hasLength(1));
      expect(post.audiences.single.id, 'a1');
      expect(post.audiences.single.name, 'Beta');
      expect(post.audiences.single.slug, 'beta');
      expect(post.audiences.single.color, '#6366F1');
    });

    test('is empty when the server omits the field', () {
      final post = UpdatifyPost.fromJson({
        'id': '1',
        'title': 'For everyone',
        'created_at': '2026-01-01T00:00:00Z',
      });

      expect(post.audiences, isEmpty);
    });
  });

  testWidgets('UpdatifyWidget fetches for its audiences and refetches on change',
      (tester) async {
    final log = <http.Request>[];
    final service = _loggingService(log);
    Widget build(List<String>? audiences) => MaterialApp(
          home: Scaffold(
            body: UpdatifyWidget(
              projectId: 'p1',
              audiences: audiences,
              service: service,
              enablePostViewTracking: false,
            ),
          ),
        );

    await tester.pumpWidget(build(const ['beta']));
    await tester.pumpAndSettle();
    expect(_listings(log).single.url.queryParameters['audience'], 'beta');

    // An equal list is not a change, so no refetch.
    await tester.pumpWidget(build(['beta']));
    await tester.pumpAndSettle();
    expect(_listings(log), hasLength(1));

    await tester.pumpWidget(build(const ['enterprise']));
    await tester.pumpAndSettle();
    expect(_listings(log), hasLength(2));
    expect(_listings(log).last.url.queryParameters['audience'], 'enterprise');
  });

  testWidgets('UpdatifyTrigger applies audiences to the count and the popup',
      (tester) async {
    final log = <http.Request>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdatifyTrigger(
            projectId: 'p1',
            audiences: const ['beta'],
            service: _loggingService(log),
            enablePostViewTracking: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final count = log.firstWhere((r) => r.url.path.endsWith('/updates_since'));
    expect(count.url.queryParameters['audience'], 'beta');

    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();

    expect(_listings(log).single.url.queryParameters['audience'], 'beta');
  });

  test('shouldAutoShowUpdatify checks against the given audiences', () async {
    final log = <http.Request>[];
    await shouldAutoShowUpdatify(
      'p1',
      audiences: const ['beta'],
      service: _loggingService(log),
    );

    expect(_listings(log).single.url.queryParameters['audience'], 'beta');
  });
}
