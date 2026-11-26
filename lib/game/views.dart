import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models.dart';
import '../ui.dart';
import '../word_art.dart';
import 'engine.dart';

class FieldPainter extends CustomPainter {
  FieldPainter({required this.hover, required this.planting});

  final Cell? hover;
  final bool planting;

  @override
  void paint(Canvas canvas, Size size) {
    final laneHeight = size.height / lanes;
    for (var lane = 0; lane < lanes; lane++) {
      canvas.drawRect(
        Rect.fromLTWH(0, lane * laneHeight, size.width, laneHeight),
        Paint()
          ..color = lane.isEven
              ? const Color(0xFF86D163)
              : const Color(0xFF77C456),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width * 0.03, size.height),
      Paint()..color = const Color(0xFFB0855A),
    );
    final soilLeft = size.width * col0 / 100;
    final soilWidth = size.width * cw * cols / 100;
    for (var lane = 0; lane < lanes; lane++) {
      final top = lane * laneHeight;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            soilLeft,
            top + laneHeight * 0.10,
            soilWidth,
            laneHeight * 0.80,
          ),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFF573A22),
      );
      for (var col = 0; col < cols; col++) {
        final left = size.width * (col0 + cw * col + 0.18) / 100;
        final width = size.width * (cw - 0.36) / 100;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            left,
            top + laneHeight * 0.12,
            width,
            laneHeight * 0.76,
          ),
          const Radius.circular(4),
        );
        canvas.drawRRect(
          rect,
          Paint()
            ..color = (lane + col).isOdd
                ? const Color(0xFF835B3C)
                : const Color(0xFF8A6141),
        );
        if (planting) {
          canvas.drawRRect(
            rect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = const Color(0x88FFEB3B),
          );
        }
        if (hover != null && hover!.lane == lane && hover!.col == col) {
          canvas.drawRRect(rect, Paint()..color = const Color(0x66FFEB3B));
          canvas.drawRRect(
            rect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..color = const Color(0xFFFFEB3B),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(FieldPainter oldDelegate) =>
      oldDelegate.hover != hover || oldDelegate.planting != planting;
}

class BeltPainter extends CustomPainter {
  BeltPainter({required this.shift});

  final double shift;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFECE5D2),
    );
    final stripe = Paint()..color = const Color(0xFFDDD3BB);
    for (var x = -48.0 + (shift % 48); x < size.width; x += 48) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 3, size.height), stripe);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, 9),
      Paint()..color = const Color(0xFF78909C),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 9, size.width, 9),
      Paint()..color = const Color(0xFF546E7A),
    );
  }

  @override
  bool shouldRepaint(BeltPainter oldDelegate) => oldDelegate.shift != shift;
}

class BeltCardView extends StatelessWidget {
  const BeltCardView({
    super.key,
    required this.card,
    required this.size,
    required this.time,
    required this.selected,
    required this.dragging,
  });

  final BeltCard card;
  final double size;
  final double time;
  final bool selected;
  final bool dragging;

  @override
  Widget build(BuildContext context) {
    final hint = time < card.hintUntil;
    final pulse = hint && !card.hintEdge ? 1 + 0.04 * math.sin(time * 14) : 1.0;
    final dying = card.dying
        ? 0.55 + 0.45 * (0.5 + 0.5 * math.sin(time * 18))
        : 1.0;
    return Opacity(
      opacity: dragging ? 0.35 : dying,
      child: Transform.scale(
        scale: pulse,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFFEFA), Color(0xFFF3EAD3)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: selected
                ? Border.all(color: const Color(0xFFFFEB3B), width: 4)
                : null,
            boxShadow: [
              if (hint)
                BoxShadow(
                  color: card.hintEdge
                      ? const Color(0x00FFFFFF)
                      : const Color(0xCCFF9800),
                  blurRadius: card.hintEdge ? 0 : 16,
                  spreadRadius: card.hintEdge ? 0 : 2,
                ),
              const BoxShadow(color: Color(0xFFC4B18A), offset: Offset(0, 5)),
            ],
          ),
          foregroundDecoration: hint && card.hintEdge
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFF5722), width: 5),
                )
              : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              WordArt(word: card.word, size: size * 0.62),
              Positioned(
                right: size * 0.06,
                bottom: size * 0.06,
                child: Container(
                  width: size * 0.16,
                  height: size * 0.13,
                  decoration: const BoxDecoration(
                    color: Color(0xFF5CC23C),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShooterView extends StatelessWidget {
  const ShooterView({
    super.key,
    required this.word,
    required this.em,
    required this.badge,
    required this.proven,
    this.fire = false,
    this.chewed = false,
    this.fade,
    this.fadeAge = 0,
  });

  final Word word;
  final double em;
  final double badge;
  final bool proven;
  final bool fire;
  final bool chewed;
  final String? fade;
  final double fadeAge;

  @override
  Widget build(BuildContext context) {
    var angle = 0.0;
    var opacity = 1.0;
    var scale = chewed ? 0.94 : 1.0;
    if (fade == 'wilt') {
      final k = (fadeAge / 0.9).clamp(0.0, 1.0);
      angle = -1.2 * k;
      opacity = 1 - k;
    } else if (fade == 'pop') {
      final k = (fadeAge / 0.26).clamp(0.0, 1.0);
      opacity = 1 - k;
      scale = 1 - 0.7 * k;
    }
    return Opacity(
      opacity: opacity,
      child: Transform.rotate(
        angle: angle,
        child: Transform.scale(
          scale: scale,
          child: SizedBox(
            width: em,
            height: em * 1.2,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CustomPaint(
                  size: Size(em, em * 1.2),
                  painter: ShooterPainter(fire: fire),
                ),
                Positioned(
                  left: em * 0.4 - badge / 2,
                  top: -badge * 0.85,
                  width: badge,
                  height: badge,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(badge * 0.2),
                      border: Border.all(
                        color: proven
                            ? const Color(0xFFFFB300)
                            : const Color(0xFF3A8F26),
                        width: math.max(2, badge * 0.06),
                      ),
                      boxShadow: [
                        if (proven)
                          const BoxShadow(
                            color: Color(0xFFFFE082),
                            spreadRadius: 2,
                          ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: WordArt(word: word, size: badge - 8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ShooterPainter extends CustomPainter {
  ShooterPainter({required this.fire});

  final bool fire;

  @override
  void paint(Canvas canvas, Size size) {
    final em = size.width;
    final headCx = em * 0.40 + (fire ? -em * 0.08 : 0);
    final headCy = em * 0.36;
    final headR = em * 0.34;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(em * 0.40, em * 0.86),
          width: em * 0.1,
          height: em * 0.42,
        ),
        Radius.circular(em * 0.05),
      ),
      Paint()..color = const Color(0xFF3A8F26),
    );
    final leaf = Paint()..color = const Color(0xFF4CAF35);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(em * 0.2, em * 1.02),
        width: em * 0.36,
        height: em * 0.18,
      ),
      leaf,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(em * 0.58, em * 1.02),
        width: em * 0.36,
        height: em * 0.18,
      ),
      leaf,
    );
    final head = Paint()
      ..shader =
          const RadialGradient(
            colors: [Color(0xFFB9F6A0), Color(0xFF5CC23C), Color(0xFF3A8F26)],
            stops: [0, 0.55, 1],
          ).createShader(
            Rect.fromCircle(center: Offset(headCx, headCy), radius: headR),
          );
    canvas.drawCircle(Offset(headCx, headCy), headR, head);
    canvas.drawCircle(
      Offset(headCx - headR * 0.12, headCy - headR * 0.08),
      headR * 0.16,
      Paint()..color = const Color(0xFF1D3A12),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(headCx + headR, headCy),
          width: em * 0.32,
          height: em * 0.26,
        ),
        Radius.circular(em * 0.1),
      ),
      Paint()..color = const Color(0xFF3A8F26),
    );
  }

  @override
  bool shouldRepaint(ShooterPainter oldDelegate) => oldDelegate.fire != fire;
}

class ZombieView extends StatelessWidget {
  const ZombieView({
    super.key,
    required this.zombie,
    required this.size,
    required this.laneHeight,
    required this.time,
  });

  final Zombie zombie;
  final double size;
  final double laneHeight;
  final double time;

  @override
  Widget build(BuildContext context) {
    final age = zombie.deadAt >= 0 ? time - zombie.deadAt : 0.0;
    var opacity = 1.0;
    var angle = 0.0;
    var scaleY = 1.0;
    if (zombie.dead) {
      final k = (age / (zombie.squash ? 0.4 : 0.55)).clamp(0.0, 1.0);
      opacity = 1 - k;
      if (zombie.squash) {
        scaleY = math.max(0.08, 1 - k);
      } else {
        angle = 1.4 * k;
      }
    }
    final font = math.min(
      laneHeight * 0.26,
      size * 1.9 / math.max(4, zombie.word.w.length),
    );
    final hint = time < zombie.hintUntil;
    final hit = time < zombie.hitUntil;
    Color sign = const Color(0xFFFFFBE9);
    Color border = const Color(0xFF5B4630);
    if (hint) {
      sign = const Color(0xFFFFE082);
      border = const Color(0xFFFF6D00);
    } else if (hit && zombie.hitOk) {
      sign = const Color(0xFFC8F7B0);
      border = const Color(0xFF2E9D1A);
    } else if (hit) {
      border = const Color(0xFFE53935);
    }
    return Opacity(
      opacity: opacity,
      child: Transform.rotate(
        angle: angle,
        child: Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.diagonal3Values(1, scaleY, 1),
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CustomPaint(
                  size: Size(size, size),
                  painter: ZombiePainter(zombie: zombie),
                ),
                Positioned(
                  top: -font * 0.15,
                  left: -size * 0.45,
                  right: -size * 0.45,
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: font * 0.28,
                        vertical: font * 0.06,
                      ),
                      decoration: BoxDecoration(
                        color: sign,
                        borderRadius: BorderRadius.circular(font * 0.35),
                        border: Border.all(
                          color: border,
                          width: math.max(2, font * 0.08),
                        ),
                      ),
                      child: Text(
                        zombie.word.w,
                        style: TextStyle(
                          fontSize: font,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                          color: const Color(0xFF2B2116),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ZombiePainter extends CustomPainter {
  ZombiePainter({required this.zombie});

  final Zombie zombie;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final skin = Color(zombie.skin);
    final cloth = Color(zombie.cloth);
    canvas.save();
    if (zombie.walking && zombie.stun <= 0 && zombie.eating == null) {
      canvas.translate(s / 2, s);
      canvas.rotate(math.sin(zombie.bob / 0.9 * math.pi) * 0.08);
      canvas.translate(-s / 2, -s);
    }
    final swing = zombie.walking && zombie.stun <= 0 && zombie.eating == null
        ? math.sin(zombie.bob / 0.45 * math.pi) * 0.35
        : 0.0;
    void leg(double x, double angle) {
      canvas.save();
      canvas.translate(x, s * 0.74);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-s * 0.07, 0, s * 0.14, s * 0.24),
          Radius.circular(s * 0.04),
        ),
        Paint()..color = const Color(0xFF4E5B6E),
      );
      canvas.restore();
    }

    leg(s * 0.38, swing);
    leg(s * 0.62, -swing);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.28, s * 0.46, s * 0.44, s * 0.32),
        Radius.circular(s * 0.06),
      ),
      Paint()..color = cloth,
    );
    final tie = Path()
      ..moveTo(s * 0.46, s * 0.48)
      ..lineTo(s * 0.54, s * 0.48)
      ..lineTo(s * 0.52, s * 0.66)
      ..lineTo(s * 0.48, s * 0.66)
      ..close();
    canvas.drawPath(tie, Paint()..color = const Color(0xFFC62828));
    final head = Paint()
      ..color = zombie.rage > 0 ? const Color(0xFFE57373) : skin;
    canvas.drawOval(
      Rect.fromLTWH(s * 0.24, s * 0.14, s * 0.52, s * 0.38),
      head,
    );
    canvas.drawCircle(
      Offset(s * 0.40, s * 0.32),
      s * 0.055,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(s * 0.62, s * 0.31),
      s * 0.06,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(s * 0.415, s * 0.33),
      s * 0.025,
      Paint()..color = Colors.black,
    );
    canvas.drawCircle(
      Offset(s * 0.635, s * 0.32),
      s * 0.025,
      Paint()..color = Colors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.42, s * 0.40, s * 0.18, s * 0.045),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF4A2020),
    );
    final arm = Paint()
      ..color = zombie.rage > 0 ? const Color(0xFFE57373) : skin;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.02, s * 0.50, s * 0.30, s * 0.09),
        Radius.circular(s * 0.05),
      ),
      arm,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.68, s * 0.54, s * 0.30, s * 0.09),
        Radius.circular(s * 0.05),
      ),
      arm,
    );
    if (zombie.armored) {
      canvas.drawArc(
        Rect.fromLTWH(s * 0.20, s * 0.08, s * 0.60, s * 0.30),
        math.pi,
        math.pi,
        true,
        Paint()..color = const Color(0xFF607D8B),
      );
    }
    if (zombie.hurt && !zombie.dead) {
      final ratio = (zombie.hp / zombie.maxHp).clamp(0.0, 1.0);
      final bar = Rect.fromLTWH(s * 0.22, s * 0.96, s * 0.56, s * 0.045);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bar, const Radius.circular(4)),
        Paint()..color = const Color(0x66000000),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bar.left, bar.top, bar.width * ratio, bar.height),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFFFF5252),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ZombiePainter oldDelegate) => true;
}

class CartView extends StatelessWidget {
  const CartView({
    super.key,
    required this.cart,
    required this.em,
    required this.time,
  });

  final Cart cart;
  final double em;
  final double time;

  @override
  Widget build(BuildContext context) {
    final bob = cart.state == 'ready' ? math.sin(time * math.pi) * 3 : 0.0;
    return Transform.translate(
      offset: Offset(0, bob),
      child: SizedBox(
        width: em,
        height: em * 0.8,
        child: SvgPicture.asset(
          'assets/images/patrol-car.svg',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

class PeaView extends StatelessWidget {
  const PeaView({super.key, required this.diameter});

  final double diameter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [Color(0xFFD6FFB8), Color(0xFF57C234), Color(0xFF2F7D1C)],
          stops: [0.3, 0.65, 1],
        ),
      ),
    );
  }
}

class FloaterView extends StatelessWidget {
  const FloaterView({super.key, required this.floater, required this.time});

  final Floater floater;
  final double time;

  @override
  Widget build(BuildContext context) {
    final dur = switch (floater.kind) {
      'word' => 1.1,
      'ring' => 0.4,
      'bad' => 0.5,
      _ => 0.6,
    };
    final k = ((time - floater.born) / dur).clamp(0.0, 1.0);
    if (floater.kind == 'ring') {
      return Opacity(
        opacity: 1 - k,
        child: Transform.scale(
          scale: 0.3 + k * 1.3,
          child: Container(
            width: floater.size,
            height: floater.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF8CFF5C), width: 3),
            ),
          ),
        ),
      );
    }
    final color = floater.kind == 'bad'
        ? const Color(0xFFFFEBEE)
        : Colors.white;
    return Opacity(
      opacity: 1 - k,
      child: Transform.translate(
        offset: Offset(0, -28 * k),
        child: Text(
          floater.text,
          style: TextStyle(
            fontSize: floater.size,
            fontWeight: FontWeight.w900,
            color: color,
            shadows: const [
              Shadow(color: Color(0xAA000000), offset: Offset(0, 2)),
            ],
          ),
        ),
      ),
    );
  }
}

class ShovelIcon extends StatelessWidget {
  const ShovelIcon({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _ShovelPainter());
  }
}

class _ShovelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final handle = Paint()
      ..color = const Color(0xFF8D6E63)
      ..strokeWidth = s * 0.12
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(s * 0.72, s * 0.18),
      Offset(s * 0.42, s * 0.48),
      handle,
    );
    final blade = Path()
      ..moveTo(s * 0.18, s * 0.55)
      ..lineTo(s * 0.48, s * 0.42)
      ..lineTo(s * 0.62, s * 0.62)
      ..lineTo(s * 0.32, s * 0.78)
      ..close();
    canvas.drawPath(blade, Paint()..color = const Color(0xFF90A4AE));
    canvas.drawPath(
      blade,
      Paint()
        ..color = const Color(0xFF37474F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class GameBanner extends StatelessWidget {
  const GameBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            shadows: [
              Shadow(color: sunDark, offset: Offset(0, 5)),
              Shadow(color: sunDark, offset: Offset(2, 0)),
              Shadow(color: sunDark, offset: Offset(-2, 0)),
            ],
          ),
        ),
      ),
    );
  }
}
