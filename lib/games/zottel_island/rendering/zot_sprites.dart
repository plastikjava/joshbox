import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_bosses_more.dart';
import 'zot_figures.dart';
import 'zot_hero.dart';
import 'zot_pen.dart';

/// Ready-made pictures. A figure has more than a hundred shapes, so every pose
/// is drawn once and then only copied.
class ZotSprites {
  static const int _idleFrames = 28, _attackFrames = 12, _walkFrames = 14;
  static const int _budget = 34 * 1000 * 1000; // pixels, 4 bytes each

  /// Device pixels per unit of the canvas, null = always draw directly.
  final double? scale;
  final Map<Object, ui.Image> _images = {};
  int _used = 0;

  ZotSprites(double this.scale);
  ZotSprites.direct() : scale = null;

  void dispose() {
    for (final i in _images.values) {
      i.dispose();
    }
    _images.clear();
    _used = 0;
  }

  /// Copies the picture [key], which covers [rect] of the canvas.
  void still(Canvas canvas, Object key, Rect rect, void Function(Canvas) create, {double alpha = 1, double maxScale = double.infinity}) {
    final s = scale;
    if (s == null) {
      if (alpha < 1) canvas.saveLayer(rect, Paint()..color = Colors.white.withValues(alpha: alpha));
      create(canvas);
      if (alpha < 1) canvas.restore();
      return;
    }
    var image = _images.remove(key);
    if (image == null) {
      final k = min(s, maxScale), w = max(1, (rect.width * k).ceil()), h = max(1, (rect.height * k).ceil());
      while (_images.isNotEmpty && _used + w * h > _budget) {
        final old = _images.remove(_images.keys.first)!;
        _used -= old.width * old.height;
        old.dispose();
      }
      final recorder = ui.PictureRecorder();
      create(Canvas(recorder)
        ..scale(w / rect.width, h / rect.height)
        ..translate(-rect.left, -rect.top));
      final picture = recorder.endRecording();
      image = picture.toImageSync(w, h);
      picture.dispose();
      _used += w * h;
    }
    _images[key] = image; // used last, removed last
    canvas.drawImageRect(
      image, Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()), rect,
      alpha >= 1 ? _copy : (Paint()..filterQuality = FilterQuality.medium..color = Colors.white.withValues(alpha: alpha)),
    );
  }

  static final Paint _copy = Paint()..filterQuality = FilterQuality.medium;

  static int _frame(double time) => (time / kZotLoop * _idleFrames).floor() % _idleFrames;
  static double _timeOf(int frame) => (frame + 0.5) / _idleFrames * kZotLoop;

  void zot(Canvas canvas, ZotKind kind, Offset foot, double size, {double time = 0, double attack = 0, ZotMood mood = ZotMood.normal, bool faceLeft = false, bool shadow = true}) {
    if (scale == null) return drawZot(canvas, kind, foot, size, time: time, attack: attack, mood: mood, faceLeft: faceLeft, shadow: shadow);
    final hits = attack > 0 && attack < 1;
    final f = hits ? (attack * _attackFrames).floor() : _frame(time);
    canvas.save();
    canvas.translate(foot.dx, foot.dy);
    if (faceLeft) canvas.scale(-1, 1);
    still(
      canvas, ('zot', kind, size, hits, f, mood, shadow),
      Rect.fromLTRB(-1.95 * size, -2.95 * size, 2.35 * size, 0.42 * size),
      (c) => drawZot(c, kind, Offset.zero, size, time: hits ? 0.5 : _timeOf(f), attack: hits ? (f + 0.5) / _attackFrames : 0, mood: mood, shadow: shadow),
      maxScale: 150 / size,
    );
    canvas.restore();
  }

  void face(Canvas canvas, ZotKind kind, Offset o, double r, {double time = 0, ZotMood mood = ZotMood.normal}) {
    if (scale == null) return drawZotFace(canvas, kind, o, r, time: time, mood: mood);
    final f = _frame(time);
    canvas.save();
    canvas.translate(o.dx, o.dy);
    still(canvas, ('face', kind, r, f, mood), Rect.fromCircle(center: Offset.zero, radius: r * 1.15), (c) => drawZotFace(c, kind, Offset.zero, r, time: _timeOf(f), mood: mood));
    canvas.restore();
  }

  static const Color unknown = Color(0xFF4A4468);

  void _dark(Canvas canvas, Object key, Rect rect, void Function(Canvas) create) => still(canvas, key, rect, (c) {
        c.saveLayer(rect, Paint()..colorFilter = const ColorFilter.mode(unknown, BlendMode.srcIn));
        create(c);
        c.restore();
      });

  /// Only the outline of a figure that is not here yet.
  void shadowOf(Canvas canvas, ZotKind kind, Offset foot, double size) {
    canvas.save();
    canvas.translate(foot.dx, foot.dy);
    _dark(canvas, ('dark', kind, size), Rect.fromLTRB(-1.95 * size, -2.95 * size, 2.35 * size, 0.42 * size), (c) => drawZot(c, kind, Offset.zero, size, shadow: false));
    canvas.restore();
  }

  void hero(Canvas canvas, Offset foot, double size, {double time = 0, double? walk, bool faceLeft = false}) {
    if (scale == null) return drawHero(canvas, foot, size, time: time, walk: walk, faceLeft: faceLeft);
    final f = walk == null ? _frame(time) : (walk * _walkFrames).floor() % _walkFrames;
    canvas.save();
    canvas.translate(foot.dx, foot.dy);
    if (faceLeft) canvas.scale(-1, 1);
    still(canvas, ('hero', size, walk != null, f), Rect.fromLTRB(-0.9 * size, -2.45 * size, 0.9 * size, 0.3 * size),
        (c) => drawHero(c, Offset.zero, size, time: walk == null ? _timeOf(f) : 1, walk: walk == null ? null : f / _walkFrames));
    canvas.restore();
  }

  void boss(Canvas canvas, ZotBoss boss, Offset foot, double size, {double time = 0, double attack = 0, double warn = 0, int heat = 0, bool shell = false, ZotElement? element, ZotMood mood = ZotMood.normal}) {
    if (scale == null) return drawBoss(canvas, boss, foot, size, time: time, attack: attack, warn: warn, heat: heat, shell: shell, element: element, mood: mood);
    final hits = attack > 0 && attack < 1, y = (warn * 6).round();
    final f = hits ? (attack * _attackFrames).floor() : _frame(time);
    canvas.save();
    canvas.translate(foot.dx, foot.dy);
    still(canvas, (boss, size, hits, f, y, heat, shell, element, mood), Rect.fromLTRB(-1.95 * size, -2.95 * size, 1.95 * size, 0.45 * size),
        (c) => drawBoss(c, boss, Offset.zero, size, time: hits ? 0.5 : _timeOf(f), attack: hits ? (f + 0.5) / _attackFrames : 0, warn: y / 6, heat: heat, shell: shell, element: element, mood: mood),
        maxScale: 170 / size);
    canvas.restore();
  }

  /// A round picture of him.
  void bossFace(Canvas canvas, ZotBoss boss, Offset o, double r, {ZotMood mood = ZotMood.normal, bool dark = false}) {
    if (dark) return shadowOfBoss(canvas, boss, o + Offset(0, r * 0.95), r * 0.72);
    canvas.save();
    canvas.translate(o.dx, o.dy);
    void draw(Canvas c) {
      c.drawCircle(Offset.zero, r, Paint()..color = const Color(0xFFCDEBA0));
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)));
      drawBoss(c, boss, Offset(0, r * 1.15), r * (boss == ZotBoss.stump ? 1.05 : 0.95), mood: mood);
      c.restore();
      c.drawCircle(Offset.zero, r, Paint()..style = PaintingStyle.stroke..strokeWidth = r * 0.13..color = Colors.white);
    }

    final rect = Rect.fromCircle(center: Offset.zero, radius: r * 1.1);
    still(canvas, ('bossface', boss, r, mood), rect, draw);
    canvas.restore();
  }

  /// Only the outline of a boss nobody has met.
  void shadowOfBoss(Canvas canvas, ZotBoss boss, Offset foot, double size) {
    canvas.save();
    canvas.translate(foot.dx, foot.dy);
    _dark(canvas, ('bossdark', boss, size), Rect.fromLTRB(-1.95 * size, -2.95 * size, 1.95 * size, 0.45 * size), (c) => drawBoss(c, boss, Offset.zero, size));
    canvas.restore();
  }

  /// A small sign of radius 1, drawn at [o] with radius [r].
  void sign(Canvas canvas, Object key, Offset o, double r, void Function(Canvas) draw, {double alpha = 1}) {
    canvas.save();
    canvas.translate(o.dx, o.dy);
    still(canvas, ('sign', key, r), Rect.fromCircle(center: Offset.zero, radius: r * 1.4), (c) {
      c.scale(r);
      draw(c);
    }, alpha: alpha);
    canvas.restore();
  }
}
