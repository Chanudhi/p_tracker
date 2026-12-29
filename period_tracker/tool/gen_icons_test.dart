// Renders the app icon artwork from the real Mascot widget.
// Run with:  flutter test tool/gen_icons_test.dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracker/widgets/fx.dart';
import 'package:period_tracker/widgets/mascot.dart';

const _s = 1024.0;

void main() {
  testWidgets('render icon artwork', (tester) async {
    tester.view.physicalSize = const Size(_s, _s);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Future<ui.Image> shoot(Widget child) async {
      final key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: key,
          child: SizedBox(width: _s, height: _s, child: child),
        ),
      ));
      await tester.pump();
      return (await tester.runAsync(() async {
        final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        return b.toImage(pixelRatio: 1);
      }))!;
    }

    Future<void> save(ui.Image img, String name) async {
      final data = (await tester.runAsync(
          () => img.toByteData(format: ui.ImageByteFormat.png)))!;
      File('assets/icon/$name').writeAsBytesSync(data.buffer.asUint8List());
    }

    Widget dot(double size) => Center(
          child: Mascot(size: size, mood: MascotMood.happy, animate: false),
        );

    // Legacy / store icon: soft gradient background with Dot.
    await save(await shoot(SoftBackdrop(animate: false, child: dot(_s * 0.74))),
        'icon.png');

    // Adaptive icon layers. Foreground must fit the inner 66% safe zone.
    await save(await shoot(Container(color: Colors.transparent, child: dot(_s * 0.88))),
        'foreground.png');
    await save(await shoot(SoftBackdrop(animate: false)), 'background.png');

    // Splash image (transparent).
    await save(await shoot(dot(_s * 0.9)), 'splash.png');
    await save(await shoot(dot(_s * 0.56)), 'splash12.png');

    // Themed (monochrome) icon: opaque body -> black, dark face -> hole.
    final fg = await shoot(dot(_s * 0.88));
    final raw = (await tester.runAsync(
        () => fg.toByteData(format: ui.ImageByteFormat.rawRgba)))!;
    final px = Uint8List.fromList(raw.buffer.asUint8List());
    for (var i = 0; i < px.length; i += 4) {
      final a = px[i + 3];
      final lum = (px[i] * 299 + px[i + 1] * 587 + px[i + 2] * 114) ~/ 1000;
      final hole = a > 128 && lum < 110;
      px[i] = 0;
      px[i + 1] = 0;
      px[i + 2] = 0;
      px[i + 3] = hole ? 0 : (a > 120 ? 255 : 0);
    }
    final mono = await tester.runAsync(() {
      final c = Completer<ui.Image>();
      ui.decodeImageFromPixels(px, _s.toInt(), _s.toInt(), ui.PixelFormat.rgba8888, c.complete);
      return c.future;
    });
    await save(mono!, 'monochrome.png');
  });
}
