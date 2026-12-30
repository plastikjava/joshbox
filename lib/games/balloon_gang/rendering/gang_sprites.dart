import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../logic/gang_engine.dart';
import '../models/gang_types.dart';
import 'gang_art.dart';

/// Ready-made pictures of heroes and balloons. A hero consists of more than a
/// hundred shapes, so every pose is drawn once and then only copied.
class GangSprites {
  static const int _idleFrames = 20, _attackFrames = 9;
  static const int _maxImages = 420;
  static const int _maxPixels = 210;

  final double devicePixelRatio;
  final Map<Object, ui.Image> _images = {};
  double _pixels = 0; // per field unit

  GangSprites(this.devicePixelRatio);

  void dispose() {
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
  }

  void setScale(double logicalPixelsPerUnit) {
    final pixels = logicalPixelsPerUnit * devicePixelRatio;
    if ((pixels - _pixels).abs() < 0.5) return;
    _pixels = pixels;
    dispose();
  }

  /// Copies the picture [key] around [center]; [half] is half its size in units.
  void _draw(Canvas canvas, Object key, Offset center, double half, void Function(Canvas) create) {
    var image = _images.remove(key);
    if (image == null) {
      if (_images.length >= _maxImages) _images.remove(_images.keys.first)?.dispose();
      final side = (half * 2 * _pixels).ceil().clamp(8, _maxPixels);
      final recorder = ui.PictureRecorder();
      final c = Canvas(recorder)
        ..scale(side / (half * 2))
        ..translate(half, half);
      create(c);
      final picture = recorder.endRecording();
      image = picture.toImageSync(side, side);
      picture.dispose();
    }
    _images[key] = image; // used last, removed last
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromCircle(center: center, radius: half),
      _copy,
    );
  }

  static final Paint _copy = Paint()..filterQuality = FilterQuality.medium;

  void guard(Canvas canvas, Guard g, Offset center, double radius, {required double attack, required double time, Offset? away}) {
    final attacking = attack > 0 && attack < 1;
    final phase = time + g.pos.x * 0.7 + g.pos.y;
    final frame = attacking ? (attack * _attackFrames).floor() : (phase / kGuardLoop * _idleFrames).floor() % _idleFrames;
    final band = g.level >= 10 ? 10 : (g.level >= 5 ? 5 : 1);
    const r = 0.62, half = r * 1.92;
    if (away != null) {
      // Pinky is out hunting: only her stand stays here
      canvas.save();
      canvas.translate(center.dx, center.dy + radius * 0.9);
      canvas.scale(radius / r);
      _draw(canvas, ('stand', band), const Offset(0, -r * 1.2), half, (c) => drawGuard(c, g.kind, const Offset(0, r * 0.3), r, level: band, body: false));
      canvas.restore();
      center = away;
    }
    canvas.save();
    // Breathing stays smooth because only the finished picture is stretched
    final breathe = sin(phase * 2.6) * 0.014;
    canvas.translate(center.dx, center.dy + radius * 0.9);
    canvas.scale((cos(g.aim) < -0.01 ? -1 : 1) * radius / r * (1 - breathe), radius / r * (1 + breathe));
    _draw(canvas, (g.kind, g.tier, band, attacking, frame, away != null), const Offset(0, -r * 1.2), half, (c) {
      drawGuard(
        c, g.kind, const Offset(0, r * 0.3), r,
        tier: g.tier,
        level: band,
        stand: away == null,
        attack: attacking ? (frame + 0.5) / _attackFrames : 0,
        time: attacking ? 0.5 : frame / _idleFrames * kGuardLoop,
      );
    });
    canvas.restore();
  }

  void balloon(Canvas canvas, Balloon b, Offset center, double time) {
    final cracks = b.kind == BalloonKind.stone ? ((1 - b.hp / b.maxHp) * 5).ceil() : 0;
    final frozen = b.freezeLeft > 0, slowed = b.slowLeft > 0;
    final r = b.kind.radius;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(sin(time * 3.2) * 0.1);
    _draw(canvas, (b.kind, cracks, frozen, slowed, b.bitten), Offset.zero, r * 2, (c) {
      drawBalloon(c, b.kind, Offset.zero, r, health: 1 - cracks / 5, slowed: slowed, frozen: frozen);
      if (!b.bitten) return;
      // Pieces are missing where Pinky gnawed
      final hole = Paint()..blendMode = BlendMode.clear;
      final rim = Paint()..color = const Color(0xFFE4E1EE);
      const marks = [(0.98, -0.42, 0.3), (0.72, -0.86, 0.3), (-1.0, 0.3, 0.27), (-0.8, 0.68, 0.24)];
      c.saveLayer(null, Paint()..blendMode = BlendMode.srcATop);
      for (final (x, y, k) in marks) {
        c.drawCircle(Offset(x * r, y * r), (k + 0.09) * r, rim);
      }
      c.restore();
      for (final (x, y, k) in marks) {
        c.drawCircle(Offset(x * r, y * r), k * r, hole);
      }
    });
    canvas.restore();
  }
}
