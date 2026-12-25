import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/orientation_controller.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/games/block_blast/models/block_levels.dart';
import 'package:joshbox/games/block_blast/rendering/block_blast_painter.dart';
import 'package:joshbox/games/block_blast/ui/block_blast_game_screen.dart';

void main() {
  group('OrientationEnforcer', () {
    testWidgets('rotates portrait viewport (600x1000) into landscape with rotated padding',
        (tester) async {
      final controller = OrientationController.custom(initial: AppOrientationMode.landscape);
      addTearDown(controller.dispose);

      Size? seenSize;
      Orientation? seenOrientation;
      EdgeInsets? seenPadding;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(600, 1000),
            padding: EdgeInsets.only(top: 24, bottom: 16),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: OrientationEnforcer(
              controller: controller,
              child: Builder(
                builder: (context) {
                  seenSize = MediaQuery.sizeOf(context);
                  seenOrientation = MediaQuery.orientationOf(context);
                  seenPadding = MediaQuery.paddingOf(context);
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      );

      final rotatedBox = tester.widget<RotatedBox>(find.byType(RotatedBox));
      expect(rotatedBox.quarterTurns, 1);
      expect(seenSize, const Size(1000, 600));
      expect(seenOrientation, Orientation.landscape);
      expect(seenPadding, const EdgeInsets.only(left: 24, right: 16));
    });

    testWidgets('does not rotate when viewport is already landscape (1000x600)', (tester) async {
      final controller = OrientationController.custom(initial: AppOrientationMode.landscape);
      addTearDown(controller.dispose);

      Size? seenSize;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(1000, 600)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: OrientationEnforcer(
              controller: controller,
              child: Builder(
                builder: (context) {
                  seenSize = MediaQuery.sizeOf(context);
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      );

      expect(find.byType(RotatedBox), findsNothing);
      expect(seenSize, const Size(1000, 600));
    });

    testWidgets('OrientationScope(any) allows portrait while mounted and restores landscape on dispose',
        (tester) async {
      final controller = OrientationController.custom(initial: AppOrientationMode.landscape);
      addTearDown(controller.dispose);

      Orientation? seenOrientation;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(600, 1000)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: OrientationEnforcer(
              controller: controller,
              child: OrientationScope(
                controller: controller,
                mode: AppOrientationMode.any,
                child: Builder(
                  builder: (context) {
                    seenOrientation = MediaQuery.orientationOf(context);
                    return const SizedBox.expand();
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(RotatedBox), findsNothing);
      expect(seenOrientation, Orientation.portrait);
      expect(controller.value, AppOrientationMode.any);

      // Unmount OrientationScope -> should restore default landscape
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(600, 1000)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: OrientationEnforcer(
              controller: controller,
              child: Builder(
                builder: (context) {
                  seenOrientation = MediaQuery.orientationOf(context);
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(controller.value, AppOrientationMode.landscape);
      expect(find.byType(RotatedBox), findsOneWidget);
      expect(seenOrientation, Orientation.landscape);
    });

    testWidgets(
        'BlockBlastGameScreen renders full-size tray previews inside OrientationEnforcer on portrait tablet (720x1200)',
        (tester) async {
      tester.view.physicalSize = const Size(720, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appState = AppState();
      final sound = SoundService(appState);

      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => OrientationEnforcer(child: child ?? const SizedBox.shrink()),
          home: BlockBlastGameScreen(
            appState: appState,
            sound: sound,
            level: BlockLevels.classic(),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(RotatedBox), findsOneWidget);

      final previewFinder = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is BlockPiecePreviewPainter,
      );
      expect(previewFinder, findsNWidgets(3));
      for (final element in previewFinder.evaluate()) {
        final box = element.renderObject as RenderBox;
        expect(box.size.width, greaterThanOrEqualTo(180));
        expect(box.size.height, greaterThanOrEqualTo(120));
      }
    });
  });
}
