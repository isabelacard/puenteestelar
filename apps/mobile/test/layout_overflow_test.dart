// Renders each screen at real phone sizes and fails on any RenderFlex overflow
// ("BOTTOM OVERFLOWED BY ..."). Run: flutter test test/layout_overflow_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:puenteestelar_app/features/badges/presentation/badges_screen.dart';
import 'package:puenteestelar_app/features/home/presentation/home_screen.dart';
import 'package:puenteestelar_app/features/home/presentation/planet_detail_screen.dart';
import 'package:puenteestelar_app/features/home/presentation/tutorial_help_screen.dart';
import 'package:puenteestelar_app/features/profile/presentation/profile_screen.dart';
import 'package:puenteestelar_app/features/teaching/presentation/teaching_session_screen.dart';

/// Logical sizes (dp). Galaxy S9 = 360x740.
const _portraitSizes = <String, Size>{
  'Galaxy S9': Size(360, 740),
  'Small 320': Size(320, 640),
};

final _screens = <String, Widget Function()>{
  'Insignias': () => const BadgesScreen(),
  'Home': () => const HomeScreen(),
  'Detalle planeta': () => const PlanetDetailScreen(planetId: 'familia'),
  'Tutorial ayuda': () => const TutorialHelpScreen(),
  'Perfil': () => const ProfileScreen(),
};

Future<List<String>> _pumpAndCollect(
  WidgetTester tester,
  Widget screen,
  Size size,
) async {
  final overflows = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final msg = details.exceptionAsString();
    if (msg.contains('overflowed')) {
      overflows.add(msg.split('\n').first);
    } else if (!msg.contains('google_fonts') && !msg.contains('font')) {
      previous?.call(details);
    }
  };

  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(debugShowCheckedModeBanner: false, home: screen),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));

  FlutterError.onError = previous;
  return overflows;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  for (final sizeEntry in _portraitSizes.entries) {
    for (final screenEntry in _screens.entries) {
      testWidgets('${screenEntry.key} @ ${sizeEntry.key}', (tester) async {
        final overflows = await _pumpAndCollect(
          tester,
          screenEntry.value(),
          sizeEntry.value,
        );
        expect(overflows, isEmpty, reason: overflows.join('\n'));
      });
    }
  }

  // Modo Enseñanza is landscape-only. Galaxy S9 landscape = 740x360.
  for (final size in const [Size(740, 360), Size(640, 320)]) {
    testWidgets(
        'Forma la palabra @ ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
      final overflows = await _pumpAndCollect(
        tester,
        const TeachingSessionScreen(planetId: 'familia', levelNumber: 1),
        size,
      );
      expect(overflows, isEmpty, reason: overflows.join('\n'));

      // Skip pill fades in at 5 s; spelling starts by itself at 10 s.
      await tester.pump(const Duration(seconds: 6));
      final pill = tester.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.text('Comenzar escaneo'),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(pill.opacity, 1);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Comenzar escaneo'), findsNothing);

      await tester.pumpWidget(const SizedBox());
    });
  }
}
