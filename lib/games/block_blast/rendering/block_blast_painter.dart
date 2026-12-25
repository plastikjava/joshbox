import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../logic/block_engine.dart';
import '../models/block_types.dart';

const List<Color> kBlockPalette = [
  Color(0xFFFF3B6B), // 0 ruby red
  Color(0xFFFF8C2B), // 1 sunset orange
  Color(0xFFFFD13B), // 2 sunny gold
  Color(0xFF33E87E), // 3 emerald green
  Color(0xFF28D6FF), // 4 electric cyan
  Color(0xFF5D7BFF), // 5 cobalt blue
  Color(0xFFC06BFF), // 6 vibrant purple
];

const List<Color> kWoodPalette = [
  Color(0xFFE07265),
  Color(0xFFE09F55),
  Color(0xFFE6C55C),
  Color(0xFF83C26E),
  Color(0xFF67B7C2),
  Color(0xFF7B93C9),
  Color(0xFFB388C4),
];

class BlockParticle {
  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife;
  final double size;
  final Color color;
  final bool isStar;
  double angle;
  final double spin;

  BlockParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.maxLife,
    required this.size,
    required this.color,
    this.isStar = false,
    this.angle = 0,
    this.spin = 0,
  }) : life = maxLife;
}

class BlockLineFlash {
  final bool horizontal;
  final int index;
  double life;
  final double maxLife;
  BlockLineFlash({required this.horizontal, required this.index, this.maxLife = 0.34})
      : life = maxLife;
}

class BlockShockwave {
  final int r;
  final int c;
  double life;
  final double maxLife;
  BlockShockwave({required this.r, required this.c, this.maxLife = 0.42}) : life = maxLife;
}

class BlockCallout {
  double x;
  double y;
  double life;
  final double maxLife;
  final String text;
  final Color color;
  final double fontSize;

  BlockCallout({
    required this.x,
    required this.y,
    required this.maxLife,
    required this.text,
    required this.color,
    this.fontSize = 26,
  }) : life = maxLife;
}

Color blockBaseColor(int colorIndex, BlockSkinId skin) {
  final idx = colorIndex.clamp(0, 6);
  if (skin == BlockSkinId.woodBlocks) return kWoodPalette[idx];
  return kBlockPalette[idx];
}

void _drawStar4(Canvas canvas, Offset center, double r, Color color) {
  final p = Path()
    ..moveTo(center.dx, center.dy - r)
    ..quadraticBezierTo(center.dx + r * 0.16, center.dy - r * 0.16, center.dx + r, center.dy)
    ..quadraticBezierTo(center.dx + r * 0.16, center.dy + r * 0.16, center.dx, center.dy + r)
    ..quadraticBezierTo(center.dx - r * 0.16, center.dy + r * 0.16, center.dx - r, center.dy)
    ..quadraticBezierTo(center.dx - r * 0.16, center.dy - r * 0.16, center.dx, center.dy - r)
    ..close();
  canvas.drawPath(p, Paint()..color = color);
}

/// Animated full-screen backdrop for Block Blast matching the active skin.
class BlockBackdropPainter extends CustomPainter {
  final BlockSkinId skin;
  final double time;

  BlockBackdropPainter(this.skin, this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final colors = switch (skin) {
      BlockSkinId.neonCube => const [Color(0xFF1A0F35), Color(0xFF28164D), Color(0xFF0E1535)],
      BlockSkinId.woodBlocks => const [Color(0xFF2E1E14), Color(0xFF473020), Color(0xFF24170F)],
      BlockSkinId.crystal => const [Color(0xFF0A1B38), Color(0xFF142D5C), Color(0xFF1B1242)],
      BlockSkinId.legoBricks => const [Color(0xFF11234A), Color(0xFF1D3B6E), Color(0xFF161D42)],
    };

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );

    // Ambient glow blobs
    for (final (center, rad, col) in [
      (Offset(size.width * 0.15, size.height * 0.2), size.width * 0.35, skin.primary.withValues(alpha: 0.18)),
      (Offset(size.width * 0.85, size.height * 0.78), size.width * 0.38, skin.secondary.withValues(alpha: 0.18)),
    ]) {
      canvas.drawCircle(
        center,
        rad,
        Paint()
          ..shader = RadialGradient(colors: [col, Colors.transparent])
              .createShader(Rect.fromCircle(center: center, radius: rad)),
      );
    }

    // Gently drifting translucent background mini-cubes
    for (var i = 0; i < 12; i++) {
      final bx = ((i * 191.0) % 1000) / 1000 * size.width;
      final by = (1.0 - (((i * 0.14 + time * (0.018 + (i % 3) * 0.005)) % 1.15) - 0.07)) * size.height;
      final sz = 16.0 + (i % 4) * 8.0;
      canvas.save();
      canvas.translate(bx + sin(time * 0.6 + i) * 14, by);
      canvas.rotate(time * 0.25 * (i.isEven ? 1 : -1) + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: sz, height: sz),
          Radius.circular(sz * 0.22),
        ),
        Paint()..color = (i.isEven ? skin.primary : skin.secondary).withValues(alpha: 0.075),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant BlockBackdropPainter oldDelegate) =>
      oldDelegate.skin != skin || oldDelegate.time != time;
}

/// Renders one rich 3D block cell tailored to [skin].
void drawBlockCell(
  Canvas canvas,
  Rect rawRect,
  int colorIndex,
  BlockSkinId skin, {
  bool hasGem = false,
  bool willClearGlow = false,
  double alpha = 1.0,
  double time = 0,
}) {
  final rect = rawRect.deflate(rawRect.width * 0.045);
  final rad = Radius.circular(rect.width * 0.2);
  final rrect = RRect.fromRectAndRadius(rect, rad);
  final base = willClearGlow
      ? Color.lerp(blockBaseColor(colorIndex, skin), Colors.white, 0.35 + 0.2 * sin(time * 14).abs())!
      : blockBaseColor(colorIndex, skin);
  final light = Color.lerp(base, Colors.white, 0.42)!;
  final dark = Color.lerp(base, Colors.black, 0.36)!;

  final needLayer = alpha < 0.99;
  if (needLayer) {
    canvas.saveLayer(rect.inflate(4), Paint()..color = Colors.white.withValues(alpha: alpha.clamp(0.0, 1.0)));
  }

  // Soft drop shadow
  canvas.drawRRect(
    rrect.shift(Offset(0, rect.height * 0.07)),
    Paint()..color = Colors.black.withValues(alpha: 0.34),
  );

  // Base fill
  canvas.drawRRect(
    rrect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [light, base, dark],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(rect),
  );

  switch (skin) {
    case BlockSkinId.neonCube:
      // 3D beveled arcade glass inner square
      final inner = RRect.fromRectAndRadius(rect.deflate(rect.width * 0.16), Radius.circular(rect.width * 0.1));
      canvas.drawRRect(
        inner,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.32),
              base.withValues(alpha: 0.05),
              Colors.black.withValues(alpha: 0.2),
            ],
          ).createShader(inner.outerRect),
      );
      canvas.drawRRect(
        inner,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, rect.width * 0.04),
      );
      // Top-left glossy highlight
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(rect.left + rect.width * 0.14, rect.top + rect.height * 0.1, rect.width * 0.56, rect.height * 0.16),
          Radius.circular(rect.width * 0.08),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.5),
      );
      break;

    case BlockSkinId.woodBlocks:
      // Subtle tactile woodgrain stripes
      canvas.save();
      canvas.clipRRect(rrect);
      final grain = Paint()
        ..color = Colors.black.withValues(alpha: 0.13)
        ..strokeWidth = max(1.0, rect.width * 0.045)
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final y = rect.top + rect.height * (0.28 + i * 0.24);
        canvas.drawLine(Offset(rect.left + 2, y), Offset(rect.right - 2, y + rect.height * 0.05), grain);
      }
      canvas.restore();
      canvas.drawRRect(
        rrect.deflate(rect.width * 0.08),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.2, rect.width * 0.05),
      );
      break;

    case BlockSkinId.crystal:
      // Faceted diamond-cut geometry inside cube
      final inset = rect.deflate(rect.width * 0.18);
      canvas.drawPath(
        Path()
          ..moveTo(rect.left, rect.top)
          ..lineTo(inset.left, inset.top)
          ..lineTo(inset.right, inset.top)
          ..lineTo(rect.right, rect.top)
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: 0.36),
      );
      canvas.drawPath(
        Path()
          ..moveTo(rect.left, rect.bottom)
          ..lineTo(inset.left, inset.bottom)
          ..lineTo(inset.right, inset.bottom)
          ..lineTo(rect.right, rect.bottom)
          ..close(),
        Paint()..color = Colors.black.withValues(alpha: 0.22),
      );
      canvas.drawRect(inset, Paint()..color = Colors.white.withValues(alpha: 0.18));
      _drawStar4(
        canvas,
        Offset(rect.left + rect.width * 0.28, rect.top + rect.height * 0.28),
        rect.width * 0.18,
        Colors.white.withValues(alpha: 0.85),
      );
      break;

    case BlockSkinId.legoBricks:
      // Iconic raised 3D circular stud in center
      final sc = rect.center;
      final sr = rect.width * 0.29;
      canvas.drawCircle(sc + Offset(0, sr * 0.18), sr, Paint()..color = Colors.black.withValues(alpha: 0.3));
      canvas.drawCircle(
        sc,
        sr,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.32, -0.32),
            colors: [light, base, dark],
          ).createShader(Rect.fromCircle(center: sc, radius: sr)),
      );
      canvas.drawCircle(
        sc,
        sr,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, rect.width * 0.045),
      );
      canvas.drawCircle(
        sc + Offset(-sr * 0.28, -sr * 0.28),
        sr * 0.24,
        Paint()..color = Colors.white.withValues(alpha: 0.65),
      );
      break;
  }

  // Crisp outer rim
  canvas.drawRRect(
    rrect,
    Paint()
      ..color = willClearGlow ? Colors.white : Colors.white.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = willClearGlow ? 2.2 : max(1.0, rect.width * 0.045),
  );

  // Embedded Golden Star Gem for Adventure collect-gems goals!
  if (hasGem) {
    final pulse = 1.0 + 0.1 * sin(time * 7);
    final gc = rect.center;
    final gr = rect.width * 0.34 * pulse;
    canvas.drawCircle(
      gc,
      gr * 1.15,
      Paint()
        ..shader = RadialGradient(
          colors: [AppColors.neonGold.withValues(alpha: 0.72), Colors.transparent],
        ).createShader(Rect.fromCircle(center: gc, radius: gr * 1.15)),
    );
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -pi / 2 + i * pi / 5 + time * 0.8;
      final rad = i.isEven ? gr : gr * 0.48;
      final x = gc.dx + cos(a) * rad;
      final y = gc.dy + sin(a) * rad;
      if (i == 0) {
        star.moveTo(x, y);
      } else {
        star.lineTo(x, y);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFE57F));
    canvas.drawPath(
      star,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, rect.width * 0.04),
    );
  }

  if (needLayer) {
    canvas.restore();
  }
}

class BlockBoardPainter extends CustomPainter {
  final BlockEngine engine;
  final BlockSkinId skin;
  final double time;
  final BlockPiece? hoverPiece;
  final int? hoverR;
  final int? hoverC;
  final ClearPreview preview;
  final bool bombArmed;
  final (int, int)? bombHover;
  final List<BlockLineFlash> flashes;
  final List<BlockShockwave> shockwaves;
  final List<BlockParticle> particles;
  final List<BlockCallout> callouts;

  BlockBoardPainter({
    required this.engine,
    required this.skin,
    required this.time,
    required this.hoverPiece,
    required this.hoverR,
    required this.hoverC,
    required this.preview,
    required this.bombArmed,
    required this.bombHover,
    required this.flashes,
    required this.shockwaves,
    required this.particles,
    required this.callouts,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const n = BlockEngine.gridSize;
    final cell = size.width / n;
    final boardRect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20));

    // Outer deep shadow
    canvas.drawRRect(
      boardRect.shift(const Offset(0, 5)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );

    // Recessed board background
    canvas.drawRRect(
      boardRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E132B), Color(0xFF141B3B)],
        ).createShader(Offset.zero & size),
    );

    canvas.save();
    canvas.clipRRect(boardRect);

    // 1. Recessed 8x8 empty slots
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final slotRect = Rect.fromLTWH(c * cell, r * cell, cell, cell).deflate(cell * 0.06);
        final inPreview = preview.rows.contains(r) || preview.cols.contains(c);
        canvas.drawRRect(
          RRect.fromRectAndRadius(slotRect, Radius.circular(cell * 0.16)),
          Paint()
            ..color = inPreview
                ? AppColors.neonGold.withValues(alpha: 0.22)
                : ((r + c).isEven ? const Color(0xFF1B234A) : const Color(0xFF171E40)),
        );
      }
    }

    // 2. Placed blocks
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final cellData = engine.board[r][c];
        if (cellData == null) continue;
        final willClear = preview.rows.contains(r) || preview.cols.contains(c);
        drawBlockCell(
          canvas,
          Rect.fromLTWH(c * cell, r * cell, cell, cell),
          cellData.colorIndex,
          skin,
          hasGem: cellData.hasGem,
          willClearGlow: willClear,
          time: time,
        );
      }
    }

    // 3. Ghost placement preview while dragging
    if (hoverPiece != null && hoverR != null && hoverC != null && engine.canPlace(hoverPiece!, hoverR!, hoverC!)) {
      for (final off in hoverPiece!.cells) {
        final r = hoverR! + off.dr;
        final c = hoverC! + off.dc;
        drawBlockCell(
          canvas,
          Rect.fromLTWH(c * cell, r * cell, cell, cell),
          hoverPiece!.colorIndex,
          skin,
          willClearGlow: !preview.isEmpty,
          alpha: 0.56,
          time: time,
        );
      }
    }

    // 4. Live "Will Clear!" row/column glow bars
    if (!preview.isEmpty) {
      final pulse = 0.65 + 0.35 * sin(time * 12);
      final glowBorder = Paint()
        ..color = AppColors.neonGold.withValues(alpha: 0.9 * pulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2;
      for (final r in preview.rows) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(2, r * cell + 2, size.width - 4, cell - 4), const Radius.circular(10)),
          glowBorder,
        );
      }
      for (final c in preview.cols) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(c * cell + 2, 2, cell - 4, size.height - 4), const Radius.circular(10)),
          glowBorder,
        );
      }
    }

    // 5. Armed Bomb 3x3 target reticle
    if (bombArmed && bombHover != null) {
      final (br, bc) = bombHover!;
      final r1 = max(0, br - 1);
      final c1 = max(0, bc - 1);
      final r2 = min(n - 1, br + 1);
      final c2 = min(n - 1, bc + 1);
      final targetRect = Rect.fromLTRB(c1 * cell, r1 * cell, (c2 + 1) * cell, (r2 + 1) * cell);
      canvas.drawRRect(
        RRect.fromRectAndRadius(targetRect, const Radius.circular(12)),
        Paint()..color = const Color(0xFFFF6D00).withValues(alpha: 0.28),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(targetRect.deflate(2), const Radius.circular(12)),
        Paint()
          ..color = const Color(0xFFFF9800)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
    }

    // 6. Line wipe laser flashes
    for (final f in flashes) {
      final t = (f.life / f.maxLife).clamp(0.0, 1.0);
      final rect = f.horizontal
          ? Rect.fromLTWH(0, f.index * cell + cell * (0.5 - 0.45 * t), size.width, cell * 0.9 * t)
          : Rect.fromLTWH(f.index * cell + cell * (0.5 - 0.45 * t), 0, cell * 0.9 * t, size.height);
      canvas.drawRect(rect, Paint()..color = AppColors.neonGold.withValues(alpha: 0.8 * t));
      final core = f.horizontal
          ? Rect.fromLTWH(0, f.index * cell + cell * (0.5 - 0.18 * t), size.width, cell * 0.36 * t)
          : Rect.fromLTWH(f.index * cell + cell * (0.5 - 0.18 * t), 0, cell * 0.36 * t, size.height);
      canvas.drawRect(core, Paint()..color = Colors.white.withValues(alpha: t));
    }

    // 7. Bomb shockwaves
    for (final sw in shockwaves) {
      final progress = 1.0 - (sw.life / sw.maxLife).clamp(0.0, 1.0);
      final c = Offset((sw.c + 0.5) * cell, (sw.r + 0.5) * cell);
      canvas.drawCircle(
        c,
        cell * (0.5 + progress * 2.2),
        Paint()
          ..color = const Color(0xFFFF9800).withValues(alpha: (1 - progress) * 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10 * (1 - progress),
      );
      canvas.drawCircle(
        c,
        cell * (0.4 + progress * 2.0),
        Paint()
          ..color = Colors.white.withValues(alpha: (1 - progress) * 0.95)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * (1 - progress),
      );
    }

    // 8. Shattering cube fragments & star particles
    for (final pt in particles) {
      final t = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      final pos = Offset(pt.x * cell, pt.y * cell);
      if (pt.isStar) {
        _drawStar4(canvas, pos, pt.size * 1.3 * t, pt.color.withValues(alpha: t));
      } else {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(pt.angle);
        final s = pt.size * t;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s, height: s), Radius.circular(s * 0.2)),
          Paint()..color = pt.color.withValues(alpha: t),
        );
        canvas.restore();
      }
    }

    // 9. Floating combo callouts
    for (final fc in callouts) {
      final t = (fc.life / fc.maxLife).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: fc.text,
          style: TextStyle(
            color: fc.color.withValues(alpha: t),
            fontSize: fc.fontSize,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(color: Colors.black.withValues(alpha: t * 0.85), blurRadius: 8, offset: const Offset(0, 2)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(fc.x * cell - tp.width / 2, fc.y * cell - tp.height / 2));
    }

    canvas.restore();

    // Beveled outer border (pulses orange/gold when Bomb is armed!)
    final borderColor = bombArmed
        ? Color.lerp(const Color(0xFFFF6D00), AppColors.neonGold, 0.5 + 0.5 * sin(time * 9))!
        : skin.primary;
    canvas.drawRRect(
      boardRect,
      Paint()
        ..color = borderColor.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );
    canvas.drawRRect(
      boardRect,
      Paint()
        ..color = borderColor.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = bombArmed ? 4.5 : 3.2,
    );
  }

  @override
  bool shouldRepaint(covariant BlockBoardPainter oldDelegate) => true;
}

/// Renders a [BlockPiece] centered in its widget (for the 3-piece tray or floating drag overlay).
class BlockPiecePreviewPainter extends CustomPainter {
  final BlockPiece piece;
  final BlockSkinId skin;
  final double? fixedCellSize;
  final double maxCellSize;
  final double alpha;

  BlockPiecePreviewPainter({
    required this.piece,
    required this.skin,
    this.fixedCellSize,
    this.maxCellSize = 72.0,
    this.alpha = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cell = fixedCellSize ??
        min(size.width / max(piece.cols, 1), size.height / max(piece.rows, 1))
            .clamp(12.0, maxCellSize);
    final totalW = piece.cols * cell;
    final totalH = piece.rows * cell;
    final left = (size.width - totalW) / 2;
    final top = (size.height - totalH) / 2;

    for (final off in piece.cells) {
      drawBlockCell(
        canvas,
        Rect.fromLTWH(left + off.dc * cell, top + off.dr * cell, cell, cell),
        piece.colorIndex,
        skin,
        alpha: alpha,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BlockPiecePreviewPainter oldDelegate) =>
      oldDelegate.piece.id != piece.id ||
      oldDelegate.skin != skin ||
      oldDelegate.fixedCellSize != fixedCellSize ||
      oldDelegate.maxCellSize != maxCellSize ||
      oldDelegate.alpha != alpha;
}
