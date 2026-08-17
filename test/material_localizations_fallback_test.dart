import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:updatify_flutter/src/material_localizations_fallback.dart';

/// An app that provides widgets localizations but not Flutter's
/// [MaterialLocalizations], the way an app rooted in a different copy of the
/// material library leaves them: that copy registers its own type instead.
Widget _appWithoutMaterialLocalizations(Widget child) => WidgetsApp(
      color: const Color(0xFF000000),
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        DefaultWidgetsLocalizations.delegate,
      ],
      home: child,
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
          PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, __) => builder(context),
      ),
    );

void main() {
  testWidgets('reports Flutter localizations missing without a MaterialApp',
      (tester) async {
    late bool available;
    await tester.pumpWidget(
      _appWithoutMaterialLocalizations(
        Builder(
          builder: (context) {
            available = MaterialLocalizationsFallback.isAvailable(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(available, isFalse, reason: 'precondition for the fallback');
  });

  testWidgets('supplies MaterialLocalizations when the app does not',
      (tester) async {
    MaterialLocalizations? resolved;
    await tester.pumpWidget(
      _appWithoutMaterialLocalizations(
        MaterialLocalizationsFallback(
          child: Builder(
            builder: (context) {
              resolved = MaterialLocalizations.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    // Resolving at all is the point; the tooltip proves it is usable.
    expect(resolved, isNotNull);
    expect(resolved!.closeButtonTooltip, isNotEmpty);
  });

  testWidgets("leaves the app's own localizations untouched when present",
      (tester) async {
    MaterialLocalizations? outer;
    MaterialLocalizations? inner;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            outer = MaterialLocalizations.of(context);
            return MaterialLocalizationsFallback(
              child: Builder(
                builder: (context) {
                  inner = MaterialLocalizations.of(context);
                  return const SizedBox.shrink();
                },
              ),
            );
          },
        ),
      ),
    );

    expect(inner, isNotNull);
    expect(
      inner,
      same(outer),
      reason: 'no new Localizations scope should be introduced',
    );
  });
}
