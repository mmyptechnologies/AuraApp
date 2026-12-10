import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/aura_theme.dart';
import 'engine/aura_session_controller.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/player/player_screen.dart';

class AuraApp extends ConsumerWidget {
  const AuraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboardingDone = ref.watch(
      auraSessionProvider.select((s) => s.onboardingComplete),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: MaterialApp(
        title: 'AURA : Mind Body Balance',
        debugShowCheckedModeBanner: false,
        theme: AuraTheme.dark,
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 550),
          child: onboardingDone
              ? const PlayerScreen(key: ValueKey('player'))
              : const OnboardingScreen(key: ValueKey('onboarding')),
        ),
      ),
    );
  }
}
