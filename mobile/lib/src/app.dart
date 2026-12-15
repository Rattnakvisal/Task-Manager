import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'features/auth/auth_screen.dart';
import 'features/home/home_shell.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/onboarding/workspace_onboarding_screen.dart';
import 'state/app_state.dart';
import 'theme/workmind_theme.dart';

export 'theme/workmind_theme.dart';

class TaskManagerApp extends StatefulWidget {
  const TaskManagerApp({super.key, required this.state});
  final AppState state;
  @override
  State<TaskManagerApp> createState() => _TaskManagerAppState();
}

class _TaskManagerAppState extends State<TaskManagerApp> {
  @override
  void initState() {
    super.initState();
    widget.state.initialize();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.state,
    builder: (context, _) => MaterialApp(
      title: 'Work-Mind',
      debugShowCheckedModeBanner: false,
      themeMode: widget.state.flutterThemeMode,
      themeAnimationDuration: const Duration(milliseconds: 260),
      themeAnimationCurve: Curves.easeOutCubic,
      theme: WorkMindTheme.light(),
      darkTheme: WorkMindTheme.dark(),
      builder: (context, child) {
        final wm = context.wm;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value:
              (wm.isDark
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark)
                  .copyWith(
                    statusBarColor: Colors.transparent,
                    systemNavigationBarColor: wm.bgElevated,
                    systemNavigationBarIconBrightness: wm.isDark
                        ? Brightness.light
                        : Brightness.dark,
                  ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: _SessionGate(state: widget.state),
    ),
  );
}

// Task updates rebuild the task views, without rebuilding the session screen.
class _SessionGate extends StatefulWidget {
  const _SessionGate({required this.state});
  final AppState state;
  @override
  State<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<_SessionGate> {
  late Object _snapshot;
  bool _showAuthentication = false;
  bool _initialRegister = false;

  Object get _current => (
    widget.state.starting,
    widget.state.readingSession,
    widget.state.api.token != null,
    widget.state.startupError,
    widget.state.user,
    widget.state.user?.onboardingCompleted,
  );

  @override
  void initState() {
    super.initState();
    _snapshot = _current;
    widget.state.addListener(_update);
  }

  void _openAuthentication({bool register = false}) {
    setState(() {
      _showAuthentication = true;
      _initialRegister = register;
    });
  }

  void _update() {
    final next = _current;
    if (next != _snapshot) {
      setState(() {
        _snapshot = next;
        // A sign-in or sign-out resets the auth sub-flow to onboarding/workspace.
        _showAuthentication = false;
        _initialRegister = false;
      });
    }
  }

  @override
  void didUpdateWidget(covariant _SessionGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      oldWidget.state.removeListener(_update);
      widget.state.addListener(_update);
      _snapshot = _current;
      _showAuthentication = false;
      _initialRegister = false;
    }
  }

  @override
  void dispose() {
    widget.state.removeListener(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _buildSession(context);

  Widget _buildSession(BuildContext context) {
    final state = widget.state;
    if (state.starting && state.readingSession) {
      // Wait for local credentials before choosing the guest or workspace UI.
      return Scaffold(backgroundColor: context.wm.bgPrimary);
    }
    if (state.user == null && state.api.token == null) {
      if (!_showAuthentication) {
        return OnboardingScreen(
          state: state,
          onGetStarted: () => _openAuthentication(register: true),
          onSignIn: () => _openAuthentication(register: false),
        );
      }
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            setState(() => _showAuthentication = false);
          }
        },
        child: AuthScreen(
          state: state,
          initialRegister: _initialRegister,
          onBackToOnboarding: () =>
              setState(() => _showAuthentication = false),
        ),
      );
    }
    if (state.user != null && !state.user!.onboardingCompleted) {
      return WorkspaceOnboardingScreen(
        key: const ValueKey('workspace-onboarding'),
        state: state,
      );
    }
    return HomeShell(key: const ValueKey('workspace'), state: state);
  }
}
