import 'package:flutter/material.dart';

/// Provides `package:flutter/material`'s [MaterialLocalizations] to [child] when
/// the surrounding app does not.
///
/// An app rooted in a different copy of the material library (a vendored fork,
/// for instance) registers *that* copy's `MaterialLocalizations` type, so a
/// lookup for Flutter's own type finds nothing and material widgets from this
/// package throw "No MaterialLocalizations found".
///
/// The English [DefaultMaterialLocalizations] is added only when Flutter's type
/// is missing, and it is merged in front of the delegates already in scope, so
/// ordinary apps keep their own localizations untouched: for a non-English
/// locale this delegate reports itself unsupported and the app's delegate still
/// wins.
class MaterialLocalizationsFallback extends StatelessWidget {
  const MaterialLocalizationsFallback({required this.child, super.key});

  final Widget child;

  /// Whether [context] can already resolve Flutter's [MaterialLocalizations].
  static bool isAvailable(BuildContext context) =>
      Localizations.of<MaterialLocalizations>(context, MaterialLocalizations) !=
      null;

  @override
  Widget build(BuildContext context) {
    if (isAvailable(context)) return child;
    // Merging requires a Localizations ancestor to read delegates and a locale
    // from; without one there is nothing to preserve, so start a fresh scope.
    if (Localizations.maybeLocaleOf(context) == null) {
      return Localizations(
        locale: const Locale('en', 'US'),
        delegates: const <LocalizationsDelegate<dynamic>>[
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        child: child,
      );
    }
    return Localizations.override(
      context: context,
      delegates: const <LocalizationsDelegate<dynamic>>[
        DefaultMaterialLocalizations.delegate,
      ],
      child: child,
    );
  }
}

/// A [ModalBottomSheetRoute] that keeps a [MaterialLocalizationsFallback] above
/// the sheet Flutter builds.
///
/// That sheet reads [MaterialLocalizations] from its own ancestors, so wrapping
/// only the sheet's content is not enough: the scope has to sit above
/// everything [buildPage] returns.
class LocalizedModalBottomSheetRoute<T> extends ModalBottomSheetRoute<T> {
  LocalizedModalBottomSheetRoute({
    required super.builder,
    required super.isScrollControlled,
    super.capturedThemes,
    super.barrierLabel,
    super.barrierOnTapHint,
    super.backgroundColor,
    super.elevation,
    super.shape,
    super.modalBarrierColor,
    super.isDismissible,
    super.enableDrag,
    super.showDragHandle,
    super.useSafeArea,
  });

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return MaterialLocalizationsFallback(
      child: super.buildPage(context, animation, secondaryAnimation),
    );
  }
}
