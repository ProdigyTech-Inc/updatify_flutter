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

/// Records the routes pushed onto the navigator it observes, so a test can tell
/// which navigator a popup landed on.
class _PushRecorder extends NavigatorObserver {
  final List<Route<dynamic>> pushed = <Route<dynamic>>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushed.add(route);
  }
}

/// An app whose home sits inside a nested [Navigator], the way a tab shell or an
/// inner router does, with an observer on each navigator.
Widget _appWithNestedNavigator({
  required _PushRecorder root,
  required _PushRecorder nested,
  required WidgetBuilder body,
}) {
  return MaterialApp(
    navigatorObservers: <NavigatorObserver>[root],
    home: Navigator(
      observers: <NavigatorObserver>[nested],
      onGenerateRoute: (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: (context) => Scaffold(body: body(context)),
      ),
    ),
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
    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tempDir.path,
    );

    // The tracking id is persisted via SharedPreferences; give tests an empty
    // in-memory store so a fresh id is generated without a platform channel.
    SharedPreferences.setMockInitialValues({});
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

  testWidgets('labels each post type with its chip', (tester) async {
    const json = '''
{
  "data": [
    {"id":"1","post_type":"update","created_at":"2026-01-01T00:00:00Z","title":"A"},
    {"id":"2","post_type":"announcement","created_at":"2026-01-01T00:00:00Z","title":"B"},
    {"id":"3","post_type":"bugfix","created_at":"2026-01-01T00:00:00Z","title":"C"},
    {"id":"4","post_type":"feature_highlight","created_at":"2026-01-01T00:00:00Z","title":"D"}
  ]
}
''';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdatifyWidget(
            projectId: 'p1',
            service: _serviceReturning(json),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Update'), findsOneWidget);
    expect(find.text('Announcement'), findsOneWidget);
    expect(find.text('Bug Fix'), findsOneWidget);
    expect(find.text('Feature Highlight'), findsOneWidget);
  });

  testWidgets('breaks HTML block elements onto separate lines',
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

    // The body renders as a single RichText containing the heading text plus
    // the list items as placeholder (WidgetSpan) glyphs. The heading must be
    // separated from the first list item by a line break, not joined to it.
    final body = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text)
        .firstWhere((s) => s.toPlainText().contains('under-the-hood'));
    final plain = body.toPlainText();

    final headingEnd = plain.indexOf('upgrades:') + 'upgrades:'.length;
    final firstItem = plain.indexOf('￼'); // first list item WidgetSpan
    expect(firstItem, greaterThan(headingEnd));
    expect(plain.substring(headingEnd, firstItem), contains('\n'));
  });

  testWidgets('renders a full-width code block', (tester) async {
    const json = '''
{
  "data": [
    {
      "id": "1",
      "post_type": "update",
      "created_at": "2026-01-01T00:00:00Z",
      "title": "T",
      "body": "<p>Intro</p><pre><code>final answer = 42;</code></pre>"
    }
  ]
}
''';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: UpdatifyWidget(
              projectId: 'p1',
              service: _serviceReturning(json),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The code content renders...
    final code = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text.toPlainText())
        .where((t) => t.contains('final answer = 42;'));
    expect(code, isNotEmpty);

    // ...and its container spans the body width (400 minus the body padding
    // of 16 on each side = 368), rather than shrinking to the text.
    final block = find
        .ancestor(
          of: find.text('final answer = 42;', findRichText: true),
          matching: find.byType(Container),
        )
        .first;
    expect(tester.getSize(block).width, 400 - 16 * 2);
  });

  testWidgets('strips the editor page-cut marker', (tester) async {
    // The page-cut element verbatim from the live API response for the example
    // project, with the surrounding content trimmed to the adjacent blocks.
    const json = r'''
{
  "data": [
    {
      "id": "1",
      "post_type": "announcement",
      "created_at": "2026-01-01T00:00:00Z",
      "title": "T",
      "body": "<p>Above the cut</p><div data-page-cut=\"true\" class=\"page-cut my-4\"><hr class=\"border-t-2 border-dashed border-gray-300\"><div class=\"text-center text-xs text-gray-500 mt-2 font-medium\">Page Cut - Content below will be hidden on index page</div></div><p>Below the cut</p>"
    }
  ]
}
''';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdatifyWidget(
            projectId: 'p1',
            service: _serviceReturning(json),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final text = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text.toPlainText())
        .join('\n');

    // The marker's caption and its dashed rule are both gone...
    expect(text, isNot(contains('Page Cut')));
    expect(find.byType(Divider), findsNothing);
    // ...while the content on both sides of the cut still renders.
    expect(text, contains('Above the cut'));
    expect(text, contains('Below the cut'));
  });

  group('blockquotes and horizontal rules', () {
    const json = '''
{
  "data": [
    {
      "id": "1",
      "post_type": "update",
      "created_at": "2026-01-01T00:00:00Z",
      "title": "T",
      "body": "<p>Intro</p><blockquote><p>Quoted</p></blockquote><hr><p>Outro</p>"
    }
  ]
}
''';

    Future<void> pumpPost(
      WidgetTester tester, {
      UpdatifyPostDecoration decoration = const UpdatifyPostDecoration(),
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdatifyWidget(
              projectId: 'p1',
              service: _serviceReturning(json),
              itemDecoration: decoration,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// The container wrapping the blockquote content.
    Container quoteContainer(WidgetTester tester) => tester.widget<Container>(
          find
              .ancestor(
                of: find.text('Quoted', findRichText: true),
                matching: find.byType(Container),
              )
              .first,
        );

    testWidgets('default to a leading bar and a hairline rule',
        (tester) async {
      await pumpPost(tester);

      final border = (quoteContainer(tester).decoration as BoxDecoration).border;
      expect(
        border,
        isA<Border>()
            .having((b) => b.left.width, 'leading bar width', 3)
            .having((b) => b.top, 'top side', BorderSide.none),
      );

      // The package default rule is 5px thick, which overpowers 14px body text.
      expect(tester.widget<Divider>(find.byType(Divider)).thickness, 1);
    });

    testWidgets('honor the decoration overrides', (tester) async {
      await pumpPost(
        tester,
        decoration: const UpdatifyPostDecoration(
          blockquoteDecoration: BoxDecoration(color: Color(0xFF00FF00)),
          blockquotePadding: EdgeInsets.all(20),
          horizontalRuleThickness: 4,
          horizontalRuleColor: Color(0xFFFF0000),
        ),
      );

      final quote = quoteContainer(tester);
      expect(
        (quote.decoration as BoxDecoration).color,
        const Color(0xFF00FF00),
      );
      expect(quote.padding, const EdgeInsets.all(20));

      final rule = tester.widget<Divider>(find.byType(Divider));
      expect(rule.thickness, 4);
      expect(rule.color, const Color(0xFFFF0000));
    });

    testWidgets('render the surrounding paragraphs alongside the quote',
        (tester) async {
      await pumpPost(tester);

      final text = tester
          .widgetList<RichText>(find.byType(RichText))
          .map((r) => r.text.toPlainText())
          .join('\n');
      expect(text, contains('Intro'));
      expect(text, contains('Quoted'));
      expect(text, contains('Outro'));
    });
  });

  testWidgets('reports a view once per post that becomes visible',
      (tester) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return request.method == 'GET'
          ? http.Response(_updatesJson, 200)
          : http.Response('', 200);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdatifyWidget(
            projectId: 'proj-1',
            service: UpdatifyService(client: client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final trackRequests = requests
        .where((r) => r.method == 'POST' && r.url.path.endsWith('/track'))
        .toList();
    expect(trackRequests, hasLength(1));

    final request = trackRequests.single;
    expect(
      request.url.path,
      '/api/projects/proj-1/updates/'
      '25af8aa0-7070-4c89-8db3-323c74fa75cf/track',
    );
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    expect(body['tracking_target_id'], isA<String>());
    expect((body['tracking_target_id'] as String), isNotEmpty);
  });

  testWidgets('does not report views when tracking is disabled',
      (tester) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return request.method == 'GET'
          ? http.Response(_updatesJson, 200)
          : http.Response('', 200);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdatifyWidget(
            projectId: 'proj-1',
            service: UpdatifyService(client: client),
            enablePostViewTracking: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(requests.where((r) => r.url.path.endsWith('/track')), isEmpty);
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

  group('voting', () {
    const updateId = '25af8aa0-7070-4c89-8db3-323c74fa75cf';

    /// A mock client that serves the fixture updates on GET and echoes the
    /// posted reaction on a `/vote` POST (or `null` when [voteReplies] maps a
    /// reaction to a toggle-off). Captured requests are appended to [requests].
    MockClient voteClient(List<http.Request> requests) {
      return MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') return http.Response(_updatesJson, 200);
        if (request.url.path.endsWith('/vote')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          // Echo the sent reaction back as the recorded one (a fresh vote).
          return http.Response(
            jsonEncode({
              'success': true,
              'update_id': updateId,
              'reaction': body['reaction'],
            }),
            200,
          );
        }
        return http.Response('', 200);
      });
    }

    testWidgets('shows thumbs up/down controls by default', (tester) async {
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

      expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
      expect(find.byIcon(Icons.thumb_down_outlined), findsOneWidget);
    });

    testWidgets('tapping upvote posts the reaction and persists it',
        (tester) async {
      final requests = <http.Request>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdatifyWidget(
              projectId: 'proj-1',
              service: UpdatifyService(client: voteClient(requests)),
              enablePostViewTracking: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.thumb_up_outlined));
      await tester.pumpAndSettle();

      final voteRequests =
          requests.where((r) => r.url.path.endsWith('/vote')).toList();
      expect(voteRequests, hasLength(1));
      final request = voteRequests.single;
      expect(
        request.url.path,
        '/api/projects/proj-1/updates/$updateId/vote',
      );
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['reaction'], 'upvote');
      expect((body['tracking_target_id'] as String), isNotEmpty);

      // The tapped control now shows its filled/active icon.
      expect(find.byIcon(Icons.thumb_up), findsOneWidget);

      // And the vote is mirrored to local storage.
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString('updatify.votes.proj-1');
      expect(stored, contains('upvote'));
      expect(stored, contains(updateId));
    });

    testWidgets('reflects a previously stored vote on open', (tester) async {
      SharedPreferences.setMockInitialValues({
        'updatify.votes.proj-1': jsonEncode({updateId: 'downvote'}),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdatifyWidget(
              projectId: 'proj-1',
              service: _serviceReturning(_updatesJson),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.thumb_down), findsOneWidget);
      expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
    });

    testWidgets('tapping the active vote toggles it off', (tester) async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') return http.Response(_updatesJson, 200);
        if (request.url.path.endsWith('/vote')) {
          // Server toggles the already-active vote off.
          return http.Response(
            jsonEncode({
              'success': true,
              'update_id': updateId,
              'reaction': null,
            }),
            200,
          );
        }
        return http.Response('', 200);
      });

      SharedPreferences.setMockInitialValues({
        'updatify.votes.proj-1': jsonEncode({updateId: 'upvote'}),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdatifyWidget(
              projectId: 'proj-1',
              service: UpdatifyService(client: client),
              enablePostViewTracking: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.thumb_up), findsOneWidget);

      await tester.tap(find.byIcon(Icons.thumb_up));
      await tester.pumpAndSettle();

      // Cleared: back to the outlined icons.
      expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
      expect(find.byIcon(Icons.thumb_up), findsNothing);

      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString('updatify.votes.proj-1');
      expect(stored, isNot(contains(updateId)));
    });

    testWidgets('hides vote controls when the server disables voting',
        (tester) async {
      const json = '''
{
  "data": [
    {"id":"1","post_type":"update","created_at":"2026-01-01T00:00:00Z","title":"A"}
  ],
  "config": {"voting_enabled": false, "widget_title": null}
}
''';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdatifyWidget(
              projectId: 'p1',
              service: _serviceReturning(json),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.thumb_up_outlined), findsNothing);
      expect(find.byIcon(Icons.thumb_down_outlined), findsNothing);
    });

    testWidgets('voteBuilder overrides the default control', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdatifyWidget(
              projectId: 'p1',
              service: _serviceReturning(_updatesJson),
              voteBuilder: (context, currentVote, onVote) =>
                  TextButton(
                onPressed: () => onVote(VoteType.up),
                child: const Text('custom vote'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('custom vote'), findsOneWidget);
      expect(find.byIcon(Icons.thumb_up_outlined), findsNothing);
    });
  });

  group('config-driven title', () {
    const jsonWithTitle = '''
{
  "data": [
    {"id":"1","post_type":"update","created_at":"2026-01-01T00:00:00Z","title":"A"}
  ],
  "config": {"voting_enabled": true, "widget_title": "What's brewing"}
}
''';

    testWidgets('showUpdatifyDialog uses the server widget_title',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showUpdatifyDialog(
                  context,
                  projectId: 'p1',
                  service: _serviceReturning(jsonWithTitle),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text("What's brewing"), findsOneWidget);
      expect(find.text('Your recent updates'), findsNothing);
    });

    testWidgets('an explicit title wins over the server widget_title',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showUpdatifyDialog(
                  context,
                  projectId: 'p1',
                  title: 'My updates',
                  service: _serviceReturning(jsonWithTitle),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('My updates'), findsOneWidget);
      expect(find.text("What's brewing"), findsNothing);
    });

    testWidgets('falls back to the default title when unset', (tester) async {
      // The fixture has no config block, so widget_title is absent.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showUpdatifyDialog(
                  context,
                  projectId: 'p1',
                  service: _serviceReturning(_updatesJson),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Your recent updates'), findsOneWidget);
    });

    testWidgets('onConfig surfaces the parsed config', (tester) async {
      UpdatifyConfig? received;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdatifyWidget(
              projectId: 'p1',
              service: _serviceReturning(jsonWithTitle),
              onConfig: (config) => received = config,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(received, isNotNull);
      expect(received!.votingEnabled, isTrue);
      expect(received!.widgetTitle, "What's brewing");
    });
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

  group('useRootNavigator', () {
    /// Taps a button that opens the popup from inside a nested navigator and
    /// reports how many routes each navigator received for it.
    Future<({int root, int nested})> openFrom(
      WidgetTester tester,
      Future<void> Function(BuildContext context) open,
    ) async {
      final root = _PushRecorder();
      final nested = _PushRecorder();
      await tester.pumpWidget(
        _appWithNestedNavigator(
          root: root,
          nested: nested,
          body: (context) => ElevatedButton(
            onPressed: () => open(context),
            child: const Text('open'),
          ),
        ),
      );
      final rootBefore = root.pushed.length;
      final nestedBefore = nested.pushed.length;

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.textContaining('v1.9.0'), findsOneWidget);
      return (
        root: root.pushed.length - rootBefore,
        nested: nested.pushed.length - nestedBefore,
      );
    }

    testWidgets('the dialog goes to the root navigator by default',
        (tester) async {
      final counts = await openFrom(
        tester,
        (context) => showUpdatifyDialog(
          context,
          projectId: 'p1',
          service: _serviceReturning(_updatesJson),
        ),
      );

      expect(counts.root, 1);
      expect(counts.nested, 0);
    });

    testWidgets('the dialog stays on the enclosing navigator when disabled',
        (tester) async {
      final counts = await openFrom(
        tester,
        (context) => showUpdatifyDialog(
          context,
          projectId: 'p1',
          service: _serviceReturning(_updatesJson),
          useRootNavigator: false,
        ),
      );

      expect(counts.root, 0);
      expect(counts.nested, 1);
    });

    testWidgets('the bottom sheet goes to the root navigator by default',
        (tester) async {
      final counts = await openFrom(
        tester,
        (context) => showUpdatifyBottomSheet(
          context,
          projectId: 'p1',
          service: _serviceReturning(_updatesJson),
        ),
      );

      expect(counts.root, 1);
      expect(counts.nested, 0);
    });

    testWidgets(
        'the bottom sheet stays on the enclosing navigator when disabled',
        (tester) async {
      final counts = await openFrom(
        tester,
        (context) => showUpdatifyBottomSheet(
          context,
          projectId: 'p1',
          service: _serviceReturning(_updatesJson),
          useRootNavigator: false,
        ),
      );

      expect(counts.root, 0);
      expect(counts.nested, 1);
    });
  });
}
