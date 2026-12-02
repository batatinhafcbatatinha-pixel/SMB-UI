import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smb_media_viewer/widgets/mono_video_viewport.dart';

void main() {
  testWidgets('Kandao SBS shows one eye; pinch zooms without resizing player', (
    tester,
  ) async {
    var interactions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonoVideoViewport(
            enabled: true,
            sourceAspectRatio: 7680 / 2160,
            showControls: true,
            onInteraction: () => interactions++,
            child: const ColoredBox(
              key: ValueKey('player'),
              color: Colors.blue,
            ),
          ),
        ),
      ),
    );
    final crop = find.byKey(const ValueKey('mono-eye-crop'));
    final player = find.byKey(const ValueKey('player'));
    final element = tester.element(player);
    final playerSize = tester.getSize(player);
    expect(playerSize.width, closeTo(tester.getSize(crop).width * 2, .01));
    // FOV is changed only by pinching: there is no FOV control.
    expect(find.byType(Slider), findsNothing);

    Rect eyeRect() => tester.getRect(crop);
    final before = eyeRect();

    // Pinch out around a point: the eye grows by the same factor on both
    // axes (no distortion), the point under the fingers stays put, and the
    // player itself is never resized (the native surface would lag behind).
    const focus = Offset(300, 300);
    final eyePointUnderFingers =
        Offset(
          (focus.dx - before.left) / before.width,
          (focus.dy - before.top) / before.height,
        );
    final a = await tester.startGesture(focus - const Offset(40, 0));
    final b = await tester.startGesture(focus + const Offset(40, 0));
    await tester.pump();
    for (var i = 1; i <= 10; i++) {
      await a.moveTo(focus - Offset(40.0 + 4 * i, 0));
      await b.moveTo(focus + Offset(40.0 + 4 * i, 0));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await tester.pump();
    final zoomed = eyeRect();
    expect(zoomed.width / before.width, greaterThan(1.2));
    expect(
      zoomed.width / zoomed.height,
      closeTo(before.width / before.height, 1e-6),
    );
    expect(
      zoomed.topLeft +
          Offset(
            zoomed.width * eyePointUnderFingers.dx,
            zoomed.height * eyePointUnderFingers.dy,
          ),
      // Within one move step: the gesture starts after the recognizer slop.
      offsetMoreOrLessEquals(focus, epsilon: 6),
    );
    expect(tester.getSize(player), playerSize);
    expect(tester.element(player), same(element));
    expect(interactions, greaterThan(0));

    // One-finger drag looks around: sideways and up/down.
    await tester.dragFrom(const Offset(400, 350), const Offset(90, 0));
    await tester.pump();
    expect(eyeRect().left, greaterThan(zoomed.left + 50));
    final afterSideways = eyeRect();
    await tester.dragFrom(const Offset(400, 350), const Offset(0, 80));
    await tester.pump();
    expect(eyeRect().top, greaterThan(afterSideways.top + 40));
    expect(eyeRect().left, afterSideways.left);

    await tester.tap(find.byTooltip('Centralizar visão'));
    await tester.pump();
    expect(eyeRect(), rectMoreOrLessEquals(before, epsilon: 1e-6));
    expect(tester.element(player), same(element));
  });
  testWidgets(
    'normal mode keeps entire frame and switching keeps player mounted',
    (tester) async {
      Widget viewer(bool enabled) => MaterialApp(
        home: Scaffold(
          body: MonoVideoViewport(
            enabled: enabled,
            sourceAspectRatio: 7680 / 2160,
            showControls: true,
            onInteraction: () {},
            child: const ColoredBox(
              key: ValueKey('player'),
              color: Colors.blue,
            ),
          ),
        ),
      );
      await tester.pumpWidget(viewer(false));
      final player = find.byKey(const ValueKey('player'));
      final element = tester.element(player);
      expect(
        tester.getSize(player),
        tester.getSize(find.byKey(const ValueKey('mono-eye-crop'))),
      );
      await tester.pumpWidget(viewer(true));
      expect(tester.element(player), same(element));
      expect(find.byTooltip('Centralizar visão'), findsOneWidget);
    },
  );
  testWidgets(
    'normal mode fills the viewport and does not resize when aspect arrives',
    (tester) async {
      // The VLC surface takes seconds to adapt after a resize, so the player
      // must keep one size while the video's real aspect ratio is discovered.
      Widget viewer(double aspect) => MaterialApp(
        home: Scaffold(
          body: MonoVideoViewport(
            enabled: false,
            sourceAspectRatio: aspect,
            showControls: false,
            onInteraction: () {},
            child: const ColoredBox(
              key: ValueKey('player'),
              color: Colors.blue,
            ),
          ),
        ),
      );
      final player = find.byKey(const ValueKey('player'));
      await tester.pumpWidget(viewer(1.0)); // size not known yet
      final viewport = tester.getSize(find.byType(MonoVideoViewport));
      expect(tester.getSize(player), viewport);
      await tester.pumpWidget(viewer(9 / 16)); // portrait video reported
      expect(tester.getSize(player), viewport);
    },
  );
}
