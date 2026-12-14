import 'package:flutter/foundation.dart';

/// The hint of the round on screen.
///
/// The round says whether a hint can help right now and what it does. The
/// lesson reads [canApply] to enable the button and calls [apply] before it
/// charges, so a hint that helps nothing costs nothing.
class RoundHint extends ChangeNotifier {
  bool Function()? _canApply;
  bool Function()? _apply;

  /// Called by the round when it is built. It does not notify: this runs during
  /// the build of the lesson, which already lays the header out.
  void bind({
    required bool Function() canApply,
    required bool Function() apply,
  }) {
    _canApply = canApply;
    _apply = apply;
  }

  /// True when the hint would change something in this round.
  bool get canApply => _canApply?.call() ?? false;

  /// Apply the hint. Returns false when it changed nothing, so the caller must
  /// not charge.
  bool apply() {
    final bool applied = _apply?.call() ?? false;
    notifyListeners();
    return applied;
  }

  /// Tell the header that the availability may have changed.
  void refresh() => notifyListeners();
}
