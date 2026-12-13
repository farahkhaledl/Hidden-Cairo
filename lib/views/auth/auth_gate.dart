import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/auth_scope.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/pyramid_emblem_3d.dart';
import 'login_screen.dart';
import 'reset_password_screen.dart';

/// Root route. Chooses what to show from the auth state and keeps the
/// navigation stack consistent when that state changes:
///
/// * restoring session → branded splash
/// * signed out (incl. expired/revoked session) → Login, stack cleared
/// * password-reset link opened → Reset Password
/// * signed in → [signedInBuilder] (Member 2's Home), then any protected
///   route the user originally tried to open
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.signedInBuilder});

  final WidgetBuilder signedInBuilder;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthController? _auth;
  AuthStatus? _last;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.of(context).auth;
    if (!identical(auth, _auth)) {
      _auth?.removeListener(_onAuth);
      _auth = auth..addListener(_onAuth);
      _last = auth.status;
    }
  }

  void _onAuth() {
    final linkError = _auth!.takeLinkError();
    if (linkError != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) HcFeedback.error(context, linkError.message);
      });
    }
    final s = _auth!.status;
    if (s == _last) return;
    _last = s;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final nav = Navigator.of(context);
      // Drop Register/Forgot/Settings/... so the gate's new content is shown
      // and no protected screen stays reachable after logout.
      nav.popUntil((r) => r.isFirst);
      if (s == AuthStatus.signedIn) {
        final pending = _auth!.takePendingRoute();
        if (pending != null) {
          nav.pushNamed(pending.name, arguments: pending.arguments);
        }
      }
    });
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuth);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = AuthScope.of(context).auth.status;
    final Widget child = switch (status) {
      AuthStatus.unknown => const _Splash(),
      AuthStatus.signedOut => const LoginScreen(),
      AuthStatus.passwordRecovery => const ResetPasswordScreen(),
      AuthStatus.signedIn => Builder(builder: widget.signedInBuilder),
    };
    return AnimatedSwitcher(
      duration: HcMotion.of(context, HcMotion.slow),
      switchInCurve: HcMotion.enter,
      child: KeyedSubtree(key: ValueKey(status), child: child),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: HcColors.night,
    body: Stack(
      children: [
        Positioned.fill(child: CairoBackdrop()),
        Center(child: PyramidEmblem3D(size: 140, interactive: false)),
      ],
    ),
  );
}
