import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'ui/screens/entry_screen.dart';
import 'ui/screens/hearing_mode_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/signing_mode_screen.dart';

/// Central routing table (MVP) — paths are stable for deep links later.
final GoRouter appRouter = GoRouter(
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      builder: (BuildContext context, GoRouterState state) =>
          const EntryScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (BuildContext context, GoRouterState state) =>
          const HomeScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (BuildContext context, GoRouterState state) =>
          const OnboardingScreen(),
    ),
    GoRoute(
      path: '/hearing',
      builder: (BuildContext context, GoRouterState state) =>
          const HearingModeScreen(),
    ),
    GoRoute(
      path: '/signing',
      builder: (BuildContext context, GoRouterState state) =>
          const SigningModeScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (BuildContext context, GoRouterState state) =>
          const SettingsScreen(),
    ),
  ],
);
