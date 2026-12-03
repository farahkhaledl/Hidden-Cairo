import 'package:flutter/material.dart';

/// Motion tokens + reduced-motion handling for the whole app.
///
/// Motion is reduced when EITHER the OS accessibility setting asks for it
/// (`MediaQuery.disableAnimations`) OR the user turned on "Reduce motion" in
/// Hidden Cairo settings (provided through [ReduceMotionScope]).
abstract final class HcMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 520);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;

  static bool reduced(BuildContext context) {
    final os = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return os || ReduceMotionScope.of(context);
  }

  /// Returns [d] or `Duration.zero` when motion is reduced.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}

class ReduceMotionScope extends InheritedWidget {
  const ReduceMotionScope({
    super.key,
    required this.reduce,
    required super.child,
  });

  final bool reduce;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReduceMotionScope>()?.reduce ??
      false;

  @override
  bool updateShouldNotify(ReduceMotionScope oldWidget) =>
      reduce != oldWidget.reduce;
}

/// Fades + lifts its child into place once, staggered by [index].
///
/// Uses a single [AnimationController] with an [Interval] (zero pending timers)
/// and pure GPU transform/opacity layers.
class HcEntrance extends StatefulWidget {
  const HcEntrance({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<HcEntrance> createState() => _HcEntranceState();
}

class _HcEntranceState extends State<HcEntrance>
    with SingleTickerProviderStateMixin {
  static const int _staggerMs = 55;
  late final int _delayMs = (_staggerMs * widget.index).clamp(0, 550);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: HcMotion.slow + Duration(milliseconds: _delayMs),
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _c,
    curve: Interval(
      _delayMs / (_delayMs + HcMotion.slow.inMilliseconds),
      1,
      curve: HcMotion.enter,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (HcMotion.reduced(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = _curved;
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.06), end: Offset.zero)
            .animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// Shared GPU-composited enter + exit page transition used by both
/// [HcPageRoute] (named routes) and [HcPageTransitionsBuilder] (`MaterialPageRoute`).
///
/// * **Entering / popping top page ([animation]):** smooth horizontal-depth
///   glide + subtle scale (`0.975 → 1.0`) + fade.
/// * **Underlying page ([secondaryAnimation]):** gently recedes (`1.0 → 0.975`
///   scale, `-3.5%` horizontal parallax, subtle dim) as a new page covers it,
///   then springs forward cleanly when the top page exits.
Widget buildHcPageTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (HcMotion.reduced(context)) return child;

  final primary = CurvedAnimation(
    parent: animation,
    curve: HcMotion.emphasized,
    reverseCurve: HcMotion.exit,
  );
  final secondary = CurvedAnimation(
    parent: secondaryAnimation,
    curve: HcMotion.emphasized,
    reverseCurve: HcMotion.enter,
  );

  // Underlying page recedes when another route pushes on top of it
  final recededChild = SlideTransition(
    position: Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.035, 0),
    ).animate(secondary),
    child: ScaleTransition(
      scale: Tween<double>(begin: 1.0, end: 0.975).animate(secondary),
      child: FadeTransition(
        opacity: Tween<double>(begin: 1.0, end: 0.86).animate(secondary),
        child: child,
      ),
    ),
  );

  // Incoming / outgoing top page
  return FadeTransition(
    opacity: CurvedAnimation(
      parent: animation,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
      reverseCurve: Curves.easeIn,
    ),
    child: SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0.065, 0),
        end: Offset.zero,
      ).animate(primary),
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.975, end: 1.0).animate(primary),
        child: recededChild,
      ),
    ),
  );
}

/// Theme-level [PageTransitionsBuilder] so direct `MaterialPageRoute` pushes
/// get the same smooth enter/exit choreography as named [HcPageRoute]s.
class HcPageTransitionsBuilder extends PageTransitionsBuilder {
  const HcPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      buildHcPageTransition(context, animation, secondaryAnimation, child);
}

/// Named-route page transition used by `AppRouter`.
class HcPageRoute<T> extends PageRouteBuilder<T> {
  HcPageRoute({required WidgetBuilder builder, super.settings})
      : super(
          transitionDuration: HcMotion.medium,
          reverseTransitionDuration: const Duration(milliseconds: 240),
          pageBuilder: (context, _, __) => builder(context),
          transitionsBuilder: buildHcPageTransition,
        );
}
