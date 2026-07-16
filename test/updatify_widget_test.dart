import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:updatify_flutter/updatify_flutter.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// The verbatim response captured from the live Updatify API for the example
/// project. Regenerate with:
///   curl 'https://updatify.io/api/v1/projects/PROJECT_ID/updates'
final _updatesJson =
    File('test/fixtures/updates.json').readAsStringSync();

/// An [UpdatifyService] backed by a [MockClient] that always responds with
/// [body] and [status].
UpdatifyService _serviceReturning(String body, {int status = 200}) {
  return UpdatifyService(
    client: MockClient((_) async => http.Response(body, status)),
  );
}

void main() {
  final tempDir = Directory.systemTemp.createTempSync('updatify_test');

  setUp(() {
    // VisibilityDetector debounces callbacks on a timer by default, which stalls
    // pumpAndSettle. Firing immediately keeps widget tests deterministic.
    VisibilityDetectorController.instance.updateInterval = Duration.zero;

    // The example post has a hero image; cached_network_image's cache manager
    // needs path_provider, which has no native impl under flutter_test. Stub it
    // so cache init succeeds and the (unavailable) download fails gracefully
    // into the image error builder instead of throwing.
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tempDir.path,
    );
  });

  tearDownAll(() => tempDir.deleteSync(recursive: true));

  testWidgets('renders the fetched post with its title and type chip',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdatifyWidget(
            projectId: 'p1',
            service: _serviceReturning(_updatesJson),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('v1.9.0'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
    expect(find.textContaining('Alex Sinelnikov'), findsOneWidget);
  });

  testWidgets('shows a loading indicator while fetching', (tester) async {
    final completer = Completer<http.Response>();
    final service = UpdatifyService(client: MockClient((_) => completer.future));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdatifyWidget(projectId: 'p1', service: service),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(http.Response(_updatesJson, 200));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('v1.9.0'), findsOneWidget);
  });

  testWidgets('shows an error message when the request fails', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdatifyWidget(
            projectId: 'p1',
            service: _serviceReturning('{}', status: 500),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Failed to load updates'), findsOneWidget);
  });

  testWidgets('itemBuilder overrides the default post widget', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdatifyWidget(
            projectId: 'p1',
            service: _serviceReturning(_updatesJson),
            itemBuilder: (context, post) => Text('custom:${post.title}'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('custom:v1.9.0 '), findsOneWidget);
    // The default chips should not render when a custom builder is used.
    expect(find.text('Update'), findsNothing);
  });

  testWidgets('showUpdatifyDialog applies borderRadius to the dialog',
      (tester) async {
    final borderRadius = BorderRadius.circular(24);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showUpdatifyDialog(
                context,
                projectId: 'p1',
                service: _serviceReturning(_updatesJson),
                borderRadius: borderRadius,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
    expect(dialog.shape, RoundedRectangleBorder(borderRadius: borderRadius));
    expect(find.textContaining('v1.9.0'), findsOneWidget);
  });
}
