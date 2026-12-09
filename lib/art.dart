import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'game.dart';

const _ink = Color(0xff05090d);

Paint _fill(Color c) => Paint()..color = c;
Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Path _poly(List<double> p) {
  final path = Path()..moveTo(p[0], p[1]);
  for (var i = 2; i < p.length; i += 2) {
    path.lineTo(p[i], p[i + 1]);
  }
  return path..close();
}

/// شكل كرتوني: تدرّج لوني مع حدّ داكن
void _shape(Canvas c, Path p, Color a, Color b, [double outline = 2.5]) {
  final r = p.getBounds();
  c.drawPath(p, Paint()..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, [a, b]));
  c.drawPath(p, _line(_ink, outline));
}

Path _oval(double x, double y, double w, double h) => Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h));

void _glow(Canvas c, Offset o, double r, Color color, [double a = .5]) {
  c.drawCircle(
      o,
      r,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(o, r, [color.withValues(alpha: a), color.withValues(alpha: a * .35), color.withValues(alpha: 0)], [0, .45, 1]));
}

void _limb(Canvas c, Offset a, Offset b, Offset d, double w, Color color) {
  final p = Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(d.dx, d.dy);
  c.drawPath(p, _line(_ink, w + 4));
  c.drawPath(p, _line(color, w));
}

void _shadow(Canvas c, double x, double y, double w) {
  final r = Rect.fromCenter(center: Offset.zero, width: w, height: w);
  c.save();
  c.translate(x, y + 3);
  c.scale(1, .2);
  c.drawOval(r, Paint()..shader = ui.Gradient.radial(Offset.zero, w / 2, [const Color(0xcc000000), const Color(0x00000000)]));
  c.restore();
}

/// الخلفية الثابتة تُرسم مرة واحدة لكل مرحلة
class Scenery {
  late final ui.Picture far, near;
  final Stage s;
  final int index;
  Scenery(this.index, List<Rect> ledges) : s = stages[index] {
    far = _record((c) => _far(c));
    near = _record((c) => _near(c, ledges));
  }

  ui.Picture _record(void Function(Canvas) draw) {
    final rec = ui.PictureRecorder();
    draw(Canvas(rec));
    return rec.endRecording();
  }

  void dispose() {
    far.dispose();
    near.dispose();
  }

  void _stone(Canvas c, Rect r, Color base, Random rnd) {
    final col = Color.lerp(base, _ink, rnd.nextDouble() * .28)!;
    final rr = RRect.fromRectAndRadius(r.deflate(1), Radius.circular(3 + rnd.nextDouble() * 4));
    c.drawRRect(rr, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [Color.lerp(col, Colors.white, .1)!, Color.lerp(col, _ink, .3)!]));
    c.drawRRect(rr, _line(_ink, 2.2));
    c.drawLine(r.topLeft + const Offset(5, 4), r.topRight + const Offset(-6, 4), _line(Colors.white.withValues(alpha: .16), 1.6));
    if (rnd.nextDouble() < .28) {
      var p = Offset(r.left + rnd.nextDouble() * r.width, r.top + 3);
      for (var i = 0; i < 3; i++) {
        final n = Offset((p.dx + rnd.nextDouble() * 18 - 9).clamp(r.left, r.right), min(r.bottom - 3, p.dy + rnd.nextDouble() * 11));
        c.drawLine(p, n, _line(_ink, 1.3));
        p = n;
      }
    }
    for (var i = 0; i < 3; i++) {
      c.drawCircle(Offset(r.left + rnd.nextDouble() * r.width, r.top + rnd.nextDouble() * r.height), rnd.nextDouble() * 1.8, _fill(_ink.withValues(alpha: .55)));
    }
  }

  void _bricks(Canvas c, double x0, double x1, double top, int rows, Color base, Random rnd, [bool broken = false]) {
    for (var row = 0; row < rows; row++) {
      for (var x = x0 - (row % 2) * 22.0; x < x1;) {
        final w = 36 + rnd.nextDouble() * 30;
        if (!broken || row > 1 || rnd.nextDouble() < .45) {
          _stone(c, Rect.fromLTWH(x, top + row * 25, w, 25), base, rnd);
        }
        x += w;
      }
    }
  }

  /// كهف ضبابي فيروزي في العمق مع أبراج قلعة بعيدة
  void _far(Canvas c) {
    final rnd = Random(index * 31 + 1);
    final len = s.length;
    final mist = Color.lerp(s.glow, s.deep, .42)!;
    c.drawRect(Rect.fromLTWH(0, 0, len, viewH),
        Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, viewH), [s.deep, mist, s.deep], [0, .55, 1]));
    for (var layer = 0; layer < 2; layer++) {
      final col = Color.lerp(mist, s.deep, .35 + layer * .35)!;
      for (var x = layer * 70.0; x < len; x += 170 + rnd.nextDouble() * 120) {
        final w = 40 + rnd.nextDouble() * 70, top = 90 + rnd.nextDouble() * 190;
        final p = Path()..moveTo(x - w, viewH);
        for (var i = 0; i <= 6; i++) {
          p.lineTo(x - w * .6 + i * w * .2 + rnd.nextDouble() * 16 - 8, i.isEven ? top + rnd.nextDouble() * 40 : top + 30);
        }
        p
          ..lineTo(x + w, viewH)
          ..close();
        c.drawPath(p, _fill(col));
        if (index >= 2 && layer == 1) {
          c.drawRect(Rect.fromLTWH(x - 24, top - 40, 48, 300), _fill(col));
          c.drawPath(_poly([x - 34, top - 40, x, top - 110, x + 34, top - 40]), _fill(col));
          c.drawRRect(RRect.fromLTRBR(x - 6, top - 10, x + 6, top + 18, const Radius.circular(6)), _fill(s.glow.withValues(alpha: .7)));
        }
      }
    }
  }

  void _web(Canvas c, double x, double w, double h, Random rnd) {
    final silk = _line(const Color(0xaad8fff4), 1.4);
    final p = Path()..moveTo(x, 70);
    for (var i = 1; i <= 5; i++) {
      p.lineTo(x + w * (i - .5) / 5, 80 + rnd.nextDouble() * h);
      p.lineTo(x + w * i / 5, 72 + rnd.nextDouble() * 25);
    }
    p.close();
    c.drawPath(p, _fill(const Color(0x40cffff0)));
    c.drawPath(p, silk);
    for (var i = 0; i < 6; i++) {
      c.drawLine(Offset(x + w * i / 5, 68), Offset(x + w * .5 + rnd.nextDouble() * 30 - 15, 90 + rnd.nextDouble() * h * .7), silk);
      c.drawArc(Rect.fromLTWH(x + w * i / 7, 70 + i * 7.0, w * .35, 24), .2, 2.7, false, silk);
    }
  }

  void _skull(Canvas c, double x, double y, double r) {
    _shape(c, _oval(x, y - r, r * 2, r * 1.8), const Color(0xffd9d6c0), const Color(0xff6d7466), 2);
    _shape(c, Path()..addRect(Rect.fromLTWH(x - r * .5, y - r * .45, r, r * .45)), const Color(0xffc4c2ac), const Color(0xff6d7466), 1.5);
    c.drawCircle(Offset(x - r * .4, y - r), r * .27, _fill(_ink));
    c.drawCircle(Offset(x + r * .4, y - r), r * .27, _fill(_ink));
  }

  void _near(Canvas c, List<Rect> ledges) {
    final rnd = Random(index * 77 + 5);
    final len = s.length;
    final stone = Color.lerp(s.wall, const Color(0xff5f8a86), .42)!;
    final back = Color.lerp(s.wall, s.deep, .25)!;
    // جدران مهدّمة خلف اللاعب
    for (var x = 0.0; x < len; x += 250) {
      final rows = 3 + rnd.nextInt(5);
      _bricks(c, x, x + 130 + rnd.nextDouble() * 90, ground - rows * 25, rows, back, rnd, true);
    }
    // أعمدة وأقواس حجرية
    for (var x = 0.0; x <= len; x += 520) {
      _bricks(c, x - 32, x + 20, 60, 15, back, rnd);
      for (var i = 1; i < 14; i++) {
        final t = i / 14;
        final px = x + 520 * t, py = 125 - sin(pi * t) * 88;
        c.save();
        c.translate(px, py);
        c.rotate(-cos(pi * t) * .48);
        _stone(c, const Rect.fromLTWH(-21, -17, 42, 34), stone, rnd);
        c.restore();
      }
      _stone(c, Rect.fromLTWH(x - 40, 108, 80, 30), stone, rnd);
    }
    for (var x = 30.0; x < len; x += 190 + rnd.nextDouble() * 90) {
      _web(c, x, 80 + rnd.nextDouble() * 70, 70 + rnd.nextDouble() * 80, rnd);
    }
    _bricks(c, 0, len, -12, 2, stone, rnd);
    // تفاصيل القلعة: رايات ونوافذ
    for (var x = 260.0; x < len; x += 1040) {
      _shape(c, _poly([x, 112, x + 52, 112, x + 52, 235, x + 26, 210, x, 235]), const Color(0xff8e2434), const Color(0xff2c0a14));
      c.drawCircle(Offset(x + 26, 155), 12, _line(const Color(0xffd0a94c), 3));
      c.drawLine(Offset(x - 8, 112), Offset(x + 60, 112), _line(const Color(0xffd0a94c), 5));
      final wx = x + 520;
      final win = Path()
        ..moveTo(wx, 290)
        ..lineTo(wx, 215)
        ..quadraticBezierTo(wx + 30, 160, wx + 60, 215)
        ..lineTo(wx + 60, 290)
        ..close();
      _shape(c, win, Color.lerp(s.glow, Colors.white, .2)!, s.deep);
      c.drawPath(win, _line(stone, 9));
      c.drawLine(Offset(wx + 30, 190), Offset(wx + 30, 290), _line(_ink, 4));
      c.drawLine(Offset(wx, 240), Offset(wx + 60, 240), _line(_ink, 4));
    }
    // الأرضية
    c.drawRect(Rect.fromLTWH(0, ground, len, viewH - ground), _fill(_ink));
    _bricks(c, 0, len, ground, 4, stone, rnd);
    c.drawLine(const Offset(0, ground + 1), Offset(len, ground + 1), _line(Color.lerp(s.glow, stone, .4)!, 3));
    // براميل وأخشاب وجماجم
    for (var x = 90.0; x < len - 200; x += 190 + rnd.nextDouble() * 200) {
      final kind = rnd.nextInt(3);
      if (kind == 0) {
        final barrel = Path()
          ..moveTo(x, ground)
          ..quadraticBezierTo(x - 12, ground - 34, x, ground - 68)
          ..lineTo(x + 46, ground - 68)
          ..quadraticBezierTo(x + 58, ground - 34, x + 46, ground)
          ..close();
        _shape(c, barrel, const Color(0xff7a5532), const Color(0xff27180d));
        for (var i = 1; i < 4; i++) {
          c.drawLine(Offset(x + i * 12, ground - 66), Offset(x + i * 12, ground - 2), _line(_ink, 1.5));
        }
        c.drawLine(Offset(x - 5, ground - 52), Offset(x + 51, ground - 52), _line(const Color(0xff38444a), 6));
        c.drawLine(Offset(x - 5, ground - 16), Offset(x + 51, ground - 16), _line(const Color(0xff38444a), 6));
      } else if (kind == 1) {
        for (var i = 0; i < 3; i++) {
          final px = x + i * 22;
          _shape(c, _poly([px, ground, px + 42 + i * 8, ground - 100 + i * 18, px + 58 + i * 8, ground - 92 + i * 18, px + 17, ground]),
              const Color(0xff6d4a2c), const Color(0xff24160c));
        }
      } else {
        _skull(c, x, ground, 17);
        _skull(c, x + 31, ground, 11);
        _skull(c, x + 54, ground, 14);
        c.drawLine(Offset(x + 70, ground - 3), Offset(x + 98, ground - 8), _line(const Color(0xffb9b7a2), 5));
      }
    }
    for (final l in ledges) {
      _bricks(c, l.left, l.right - 36, l.top, 1, stone, rnd);
      _stone(c, Rect.fromLTRB(l.right - 66, l.top, l.right, l.bottom + 3), stone, rnd);
      c.drawLine(l.topLeft + const Offset(4, 1), l.topRight + const Offset(-4, 1), _line(s.glow.withValues(alpha: .55), 3));
    }
    // العمود الأوسط المضيء
    final px = len / 2;
    final body = Path()..addRect(Rect.fromLTRB(px - 34, 130, px + 34, ground - 24));
    _shape(c, body, const Color(0xff9ad62c), const Color(0xff1d4a1c), 4);
    for (var i = -2; i <= 2; i++) {
      c.drawLine(Offset(px + i * 12, 140), Offset(px + i * 12 + rnd.nextDouble() * 8 - 4, ground - 30), _line(const Color(0x66102a0a), 2.5));
    }
    _stone(c, Rect.fromLTWH(px - 54, 108, 108, 28), stone, rnd);
    _stone(c, Rect.fromLTWH(px - 44, 62, 88, 48), stone, rnd);
    _skull(c, px, 100, 13);
    _stone(c, Rect.fromLTWH(px - 50, ground - 26, 100, 26), stone, rnd);
  }
}

void _helmet(Canvas c, Color light, Color dark) {
  const bone = Color(0xfff1ead0);
  _shape(c, _poly([-10, -79, -22, -97, -2, -85]), bone, const Color(0xff77715a), 1.8);
  _shape(c, _poly([10, -82, 23, -99, 18, -74]), bone, const Color(0xff77715a), 1.8);
  _shape(c, Path()
    ..moveTo(-15, -56)
    ..quadraticBezierTo(-19, -86, 2, -87)
    ..quadraticBezierTo(21, -84, 19, -64)
    ..lineTo(11, -53)
    ..close(), light, dark);
  _shape(c, _poly([-1, -73, 20, -69, 19, -64, 8, -64, 9, -56, 4, -55, 3, -65, -2, -67]), _ink, _ink, 1);
  _glow(c, const Offset(12, -67), 7, const Color(0xff9fefff), .8);
  c.drawLine(const Offset(2, -86), const Offset(6, -73), _line(dark, 2.5));
  for (final dx in [-10.0, -3.0, 4.0]) {
    c.drawCircle(Offset(dx, -60), 1.3, _fill(dark));
  }
  // وشاح أحمر حول الرقبة
  _shape(c, _poly([-16, -58, 14, -56, 9, -48, -12, -50]), const Color(0xffd8303a), const Color(0xff650a16), 2);
}

/// صورة وجه المحارب في واجهة اللعب
class PortraitPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size size) {
    final k = size.width / 52;
    c.clipPath(Path()..addOval(Offset.zero & size));
    c.drawRect(Offset.zero & size, _fill(const Color(0xff16303a)));
    c.scale(k);
    c.translate(25, 97);
    _shape(c, _poly([-24, -40, -14, -56, 16, -56, 24, -40]), const Color(0xff9fb4bc), const Color(0xff33454f));
    _helmet(c, const Color(0xffb7cbd2), const Color(0xff33454f));
  }

  @override
  bool shouldRepaint(PortraitPainter old) => false;
}

/// أيقونات أزرار القتال: 0 سيف، 1 هلال الطاقة
class IconArt extends CustomPainter {
  final int type;
  IconArt(this.type);
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 100);
    if (type == 0) {
      c.translate(50, 50);
      c.rotate(-pi / 4);
      _shape(c, _poly([-14, -7, 30, -7, 44, 0, 30, 7, -14, 7]), Colors.white, const Color(0xff8fb2c4), 3);
      _shape(c, Path()..addRect(const Rect.fromLTWH(-22, -19, 8, 38)), Colors.white, const Color(0xff8fb2c4), 3);
      _shape(c, Path()..addRect(const Rect.fromLTWH(-39, -5, 17, 10)), Colors.white, const Color(0xff8fb2c4), 3);
    } else {
      final p = Path()
        ..moveTo(14, 72)
        ..cubicTo(60, 80, 96, 40, 76, 14)
        ..cubicTo(72, 44, 50, 66, 14, 72)
        ..close();
      _glow(c, const Offset(55, 48), 50, const Color(0xff2aa8ff), .6);
      _shape(c, p, Colors.white, const Color(0xff1e88ff), 2);
      c.drawArc(const Rect.fromLTWH(16, 20, 62, 62), 2.6, 2.4, false, _line(const Color(0xff6fd8ff), 6));
    }
  }

  @override
  bool shouldRepaint(IconArt old) => old.type != type;
}

/// قلعة تحت ضوء القمر لخلفية خريطة المراحل
class CastlePainter extends CustomPainter {
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final rnd = Random(4);
    c.drawRect(Offset.zero & size,
        Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), const [Color(0xff04101c), Color(0xff12565a), Color(0xff041214)], [0, .62, 1]));
    for (var i = 0; i < 70; i++) {
      c.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * .5), rnd.nextDouble() * 1.5, _fill(Colors.white54));
    }
    final moon = Offset(w * .82, h * .2);
    _glow(c, moon, h * .35, const Color(0xff6fffe0), .35);
    c.drawCircle(moon, h * .08, _fill(const Color(0xffe4fff6)));
    c.drawPath(_poly([0, h * .75, w * .18, h * .4, w * .33, h * .7, w * .5, h * .45, w * .72, h * .72, w * .9, h * .42, w, h * .62, w, h, 0, h]),
        _fill(const Color(0xff0b2c33)));
    const dark = Color(0xff06161c);
    c.drawRect(Rect.fromLTRB(w * .18, h * .6, w * .82, h), _fill(dark));
    for (var x = w * .18; x < w * .82; x += 28) {
      c.drawRect(Rect.fromLTWH(x, h * .6 - 12, 16, 13), _fill(dark));
    }
    const towers = [(.16, .42), (.3, .3), (.5, .2), (.7, .32), (.84, .46)];
    for (final (tx, ty) in towers) {
      final x = w * tx, y = h * ty, half = w * .035;
      c.drawRect(Rect.fromLTRB(x - half, y, x + half, h), _fill(dark));
      c.drawPath(_poly([x - half * 1.35, y, x, y - h * .16, x + half * 1.35, y]), _fill(const Color(0xff123640)));
      c.drawLine(Offset(x, y - h * .16), Offset(x, y - h * .22), _line(dark, 2));
      c.drawPath(_poly([x, y - h * .22, x + 22, y - h * .2, x, y - h * .18]), _fill(const Color(0xffa82c3c)));
      for (var k = 0; k < 3; k++) {
        final o = Offset(x, y + 24 + k * h * .12);
        _glow(c, o, 14, const Color(0xffffb347), .55);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: 7, height: 15), const Radius.circular(4)), _fill(const Color(0xffffd58a)));
      }
    }
    c.drawPath(
        Path()
          ..moveTo(w * .45, h)
          ..lineTo(w * .45, h * .8)
          ..quadraticBezierTo(w * .5, h * .68, w * .55, h * .8)
          ..lineTo(w * .55, h)
          ..close(),
        _fill(const Color(0xff1d8f7a)));
    for (var row = 0; row < 3; row++) {
      for (var x = -(row % 2) * 30.0; x < w; x += 60) {
        final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, h - 66 + row * 22, 58, 21), const Radius.circular(4));
        c.drawRRect(r, _fill(Color.lerp(const Color(0xff2b4f55), dark, rnd.nextDouble() * .7)!));
      }
    }
  }

  @override
  bool shouldRepaint(CastlePainter old) => false;
}

class GamePainter extends CustomPainter {
  final Game g;
  final Scenery scene;
  GamePainter(this.g, this.scene) : super(repaint: g);

  @override
  bool shouldRepaint(GamePainter old) => old.g != g;

  @override
  void paint(Canvas c, Size size) {
    final k = size.height / viewH;
    g.viewW = size.width / k;
    final t = g.time, glow = g.stage.glow;
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(k);
    if (g.shake > 0) c.translate(sin(t * 90) * g.shake * 22, cos(t * 77) * g.shake * 16);

    c.save();
    c.translate(-g.cam * .5, 0);
    c.drawPicture(scene.far);
    c.restore();
    c.drawRect(Rect.fromLTWH(-20, -20, g.viewW + 40, viewH + 40), _fill(const Color(0x33000308)));

    c.save();
    c.translate(-g.cam, 0);
    c.drawPicture(scene.near);

    // الضوء السحري
    final px = g.stage.length / 2, pulse = 1 + sin(t * 2.4) * .06;
    final core = Offset(px, 227 + sin(t * 2) * 4);
    _glow(c, core, 430 * pulse, glow, .28);
    _glow(c, core, 90 * pulse, glow, .85);
    const lime = Color(0xffb8ff3a);
    _glow(c, core, 150 * pulse, lime, .55);
    _shape(c, Path()
      ..moveTo(px - 18, 238)
      ..quadraticBezierTo(px - 28, 208, px - 5 + sin(t * 8) * 6, 176 - sin(t * 13) * 5)
      ..quadraticBezierTo(px + 2, 202, px + 14, 196)
      ..quadraticBezierTo(px + 28, 222, px + 18, 238)
      ..close(), const Color(0xfff6ffc0), const Color(0xff55c818), 1.5);
    _shape(c, _oval(px, 250, 30, 26), const Color(0xff25401c), _ink);
    c.drawCircle(Offset(px - 6, 249), 4, _fill(lime));
    c.drawCircle(Offset(px + 6, 249), 4, _fill(lime));
    _shape(c, _poly([px - 24, 236, px + 24, 236, px + 13, 244, px - 13, 244]), const Color(0xff31471f), _ink);
    _limb(c, Offset(px, 262), Offset(px, 280), Offset(px, 298), 7, const Color(0xff20301a));
    c.save();
    c.translate(px, ground + 8);
    c.scale(1, .18);
    _glow(c, Offset.zero, 260, glow, .5);
    c.restore();
    for (var x = 330.0; x < g.stage.length; x += 520) {
      if (x < g.cam - 200 || x > g.cam + g.viewW + 200) continue;
      final f = 1 + sin(t * 11 + x) * .1;
      _limb(c, Offset(x, 236), Offset(x, 222), Offset(x, 208), 6, const Color(0xff5a4630));
      _glow(c, Offset(x, 194), 120 * f, const Color(0xff2b9dff), .4);
      _shape(c, Path()
        ..moveTo(x - 10, 204)
        ..quadraticBezierTo(x - 14, 188, x + sin(t * 9 + x) * 5, 170 - 6 * f)
        ..quadraticBezierTo(x + 14, 188, x + 10, 204)
        ..close(), const Color(0xffd8fbff), const Color(0xff1678d0), 1);
    }

    _portal(c, t);
    for (final i in g.items) {
      if (!i.taken) _item(c, i, t);
    }
    for (final f in g.foes) {
      if (f.x > g.cam - 250 && f.x < g.cam + g.viewW + 250) _foe(c, f, t);
    }
    _hero(c, g.hero);
    for (final s in g.shots) {
      _shot(c, s, t);
    }
    for (final s in g.sparks) {
      final a = (s.life / s.max).clamp(0.0, 1.0);
      c.drawLine(Offset(s.x, s.y), Offset(s.x - s.vx * .02, s.y - s.vy * .02), _line(s.color.withValues(alpha: a), s.size)..blendMode = BlendMode.plus);
    }
    for (final p in g.pops) {
      final tp = TextPainter(
        text: TextSpan(
            text: p.text,
            style: TextStyle(
                color: p.color.withValues(alpha: min(1.0, p.life * 2)),
                fontSize: 19,
                fontWeight: FontWeight.w900,
                shadows: const [Shadow(color: Colors.black, blurRadius: 3, offset: Offset(1, 2))])),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(c, Offset(p.x - tp.width / 2, p.y - tp.height / 2));
      tp.dispose();
    }
    c.restore();

    // ضباب وجزيئات مضيئة
    for (var i = 0; i < 9; i++) {
      final x = (i * 190 + t * (12 + i % 3 * 7) - g.cam * .8) % (g.viewW + 400) - 200;
      c.save();
      c.translate(x, 420.0 + (i % 3) * 28);
      c.scale(1, .3);
      c.drawCircle(Offset.zero, 170, Paint()..shader = ui.Gradient.radial(Offset.zero, 170, [glow.withValues(alpha: .11), glow.withValues(alpha: 0)]));
      c.restore();
    }
    for (var i = 0; i < 45; i++) {
      final x = (i * 137.0 + sin(t * .7 + i) * 30 - g.cam * (.4 + i % 4 * .2)) % g.viewW;
      final y = 450 - (i * 53.0 + t * (9 + i % 5 * 4)) % 420;
      _glow(c, Offset(x, y), 3.0 + i % 3 * 2, glow, .35 + .35 * sin(t * 3 + i).abs());
    }
    final center = Offset(g.viewW / 2, viewH / 2);
    c.drawRect(Rect.fromLTWH(-20, -20, g.viewW + 40, viewH + 40),
        Paint()..shader = ui.Gradient.radial(center, g.viewW * .68, [const Color(0x00000000), const Color(0x22000000), const Color(0xd0000000)], [0, .6, 1]));
    c.restore();
  }

  void _portal(Canvas c, double t) {
    final x = g.stage.length - 80, open = g.remaining == 0;
    final color = open ? g.stage.glow : const Color(0xff9a2b2b);
    final p = Path()
      ..moveTo(x - 48, ground)
      ..lineTo(x - 48, ground - 100)
      ..quadraticBezierTo(x, ground - 185, x + 48, ground - 100)
      ..lineTo(x + 48, ground)
      ..close();
    _shape(c, p, Color.lerp(color, _ink, .5)!, _ink);
    c.drawPath(p, _line(const Color(0xff52686e), 11));
    _glow(c, Offset(x, ground - 70), open ? 120 + sin(t * 4) * 12 : 60, color, .55);
    if (open) {
      for (var i = 0; i < 4; i++) {
        c.drawArc(Rect.fromCircle(center: Offset(x, ground - 70), radius: 12.0 + i * 8), t * (3 - i * .5) + i, 3, false, _line(Colors.white70, 2.5));
      }
    } else {
      for (var i = -2; i <= 2; i++) {
        c.drawLine(Offset(x + i * 17, ground - 120), Offset(x + i * 17, ground), _line(const Color(0xff2e3538), 6));
      }
    }
  }

  void _item(Canvas c, Item i, double t) {
    if (i.chest) {
      _glow(c, Offset(i.x, i.y - 18), 55, const Color(0xffffb52e), .4);
      _shape(c, Path()..addRRect(RRect.fromLTRBR(i.x - 24, i.y - 26, i.x + 24, i.y, const Radius.circular(4))), const Color(0xff8a5a2c), const Color(0xff3a2210));
      _shape(c, Path()
        ..moveTo(i.x - 24, i.y - 26)
        ..quadraticBezierTo(i.x, i.y - 50, i.x + 24, i.y - 26)
        ..close(), const Color(0xffa06a33), const Color(0xff4a2c14));
      _shape(c, Path()..addRect(Rect.fromLTWH(i.x - 5, i.y - 30, 10, 13)), const Color(0xffffe08a), const Color(0xffa9791c), 1.5);
    } else {
      final y = i.y - 24 + sin(t * 4) * 4;
      _glow(c, Offset(i.x, y), 34, const Color(0xff5cff7a), .6);
      _shape(c, _oval(i.x, y + 3, 18, 20), const Color(0xffb6ffb0), const Color(0xff12803a));
      _shape(c, Path()..addRect(Rect.fromLTWH(i.x - 4, y - 14, 8, 8)), const Color(0xffc9a46a), const Color(0xff6a4a24), 1.5);
    }
  }

  void _shot(Canvas c, Shot s, double t) {
    final d = s.vx > 0 ? 1.0 : -1.0;
    if (s.type == 3) {
      c.save();
      c.translate(s.x, s.y);
      c.scale(d, 1);
      _glow(c, Offset.zero, 75, const Color(0xff1e90ff), .6);
      final p = Path()
        ..moveTo(-26, -50)
        ..quadraticBezierTo(52, 0, -26, 50)
        ..quadraticBezierTo(14, 0, -26, -50)
        ..close();
      c.drawPath(p, _fill(const Color(0xffbff0ff)));
      c.drawPath(p, _line(const Color(0xff2aa8ff), 4));
      c.restore();
    } else if (s.type == 0) {
      c.drawLine(Offset(s.x - d * 26, s.y), Offset(s.x, s.y), _line(const Color(0xffb88a52), 3));
      c.drawPath(_poly([s.x + d * 10, s.y, s.x - d * 2, s.y - 5, s.x - d * 2, s.y + 5]), _fill(const Color(0xffdfeaf0)));
      c.drawPath(_poly([s.x - d * 20, s.y, s.x - d * 32, s.y - 6, s.x - d * 28, s.y, s.x - d * 32, s.y + 6]), _fill(const Color(0xff49e0c0)));
    } else if (s.type == 1) {
      _glow(c, Offset(s.x, s.y), 42, const Color(0xffff6a1f), .8);
      c.drawCircle(Offset(s.x, s.y), 10 + sin(t * 30) * 2, _fill(const Color(0xffffe0a0)));
    } else {
      _glow(c, Offset(s.x, ground), 55, const Color(0xffff5a2a), .6);
      _shape(c, _poly([s.x - 24, ground, s.x - 8, ground - 24, s.x, ground - 8, s.x + 10, ground - 32, s.x + 24, ground]), const Color(0xffffc070), const Color(0xff8a2a10));
    }
  }

  void _hero(Canvas c, Knight h) {
    _shadow(c, h.x, h.grounded ? h.y : ground, 76);
    c.save();
    c.translate(h.x, h.y);
    c.scale(h.dir.toDouble(), 1);
    if (g.lost) {
      c.rotate(-pi / 2 * min(1.0, g.endT * 3));
    } else if (h.roll > 0) {
      c.translate(0, -32);
      c.rotate((1 - h.roll / .38) * pi * 2);
      c.scale(.82);
      c.translate(0, 38);
    }
    if (h.inv > 0 && h.roll == 0 && h.spin == 0 && (g.time * 18).floor().isOdd) {
      c.saveLayer(const Rect.fromLTRB(-120, -150, 120, 30), _fill(const Color(0x77ffffff)));
    } else {
      c.save();
    }
    final run = h.grounded && h.vx.abs() > 40;
    final sw = run ? sin(h.anim) : 0.0;
    final bob = run ? cos(h.anim * 2).abs() * 3 : sin(h.anim) * 1.5;
    final air = !h.grounded;
    final wave = sin(g.time * 7) * 6 + (run ? 14 : 0);
    // العباءة
    _shape(c, Path()
      ..moveTo(6, -58 - bob)
      ..quadraticBezierTo(-24, -68, -46 - wave, -50)
      ..lineTo(-32 - wave * .6, -49)
      ..lineTo(-44 - wave, -32)
      ..quadraticBezierTo(-20, -44, 2, -46)
      ..close(), const Color(0xffe0333a), const Color(0xff5c0712));
    _limb(c, const Offset(-6, -42), const Offset(-22, -30), const Offset(-30, -24), 6, const Color(0xff33454f));
    _shape(c, _poly([-30, -27, -66, -8, -72, -2, -62, -3, -28, -21]), const Color(0xffeaf6ff), const Color(0xff5d7884), 1.8);
    // الساقان
    _limb(c, const Offset(-6, -26), Offset(-8 - sw * 11, air ? -16 : -13), Offset(-7 - sw * 19, air ? -8 : -3.0 - max(0.0, -sw) * 7), 9, const Color(0xff2b3a44));
    _limb(c, const Offset(7, -26), Offset(10 + sw * 11, air ? -18 : -13), Offset(8 + sw * 19, air ? -3 : -3.0 - max(0.0, sw) * 7), 9, const Color(0xff3c505c));
    c.translate(0, -bob);
    // الدرع
    final tier = min(Save.armor, 8) / 8;
    final light = Color.lerp(const Color(0xff9fb4bc), const Color(0xffffe9a8), tier)!;
    final dark = Color.lerp(const Color(0xff33454f), const Color(0xff6e5018), tier)!;
    _shape(c, _poly([-15, -54, 15, -54, 13, -28, 0, -20, -13, -28]), light, dark);
    _shape(c, _poly([-13, -30, 13, -30, 15, -22, -15, -22]), const Color(0xff6a4a2c), const Color(0xff2c1c10), 1.5);
    c.drawLine(const Offset(0, -52), const Offset(0, -32), _line(dark, 2));
    c.drawLine(const Offset(5, -47), const Offset(10, -39), _line(_ink.withValues(alpha: .5), 1));
    _helmet(c, light, dark);
    _shape(c, _oval(-11, -51, 16, 13), light, dark);

    final metal = Color.lerp(const Color(0xffeaf6ff), const Color(0xff7dffe4), min(Save.sword, 8) / 8)!;
    if (h.shoot > 0) {
      _limb(c, const Offset(6, -48), const Offset(16, -45), const Offset(28, -47), 7, dark);
      c.drawArc(const Rect.fromLTWH(10, -74, 28, 54), -pi / 2, pi, false, _line(const Color(0xff9a6a34), 5));
      c.drawPath(Path()
        ..moveTo(24, -74)
        ..lineTo(12, -47)
        ..lineTo(24, -20), _line(Colors.white70, 1.2));
    } else {
      // زاوية السيف
      var a = .75 + sw * .15;
      var p = 0.0;
      if (h.atk > 0) {
        p = 1 - h.atk / h.atkLen;
        final e = Curves.easeOutCubic.transform(p);
        a = switch (h.combo) { 0 => -2.2 + e * 3.4, 1 => 1.5 - e * 3.2, _ => -2.9 + e * 4.4 };
      }
      if (h.spin > 0) a = g.time * 28;
      if (h.block) a = -1.3;
      if (h.atk > 0 || h.spin > 0) {
        final rect = Rect.fromCircle(center: const Offset(6, -42), radius: h.spin > 0 ? 96 : (h.combo == 2 ? 70 : 58));
        final start = h.combo == 0 ? -2.2 : (h.combo == 1 ? a : -2.9);
        final sweep = h.spin > 0 ? pi * 2 : (a - start).abs().clamp(0.0, 2.6);
        c.drawArc(rect, h.spin > 0 ? 0 : (h.combo == 1 ? start : a - sweep), sweep, false,
            _line(const Color(0xff2aa8ff).withValues(alpha: .8 * (1 - p * .5)), 18)..blendMode = BlendMode.plus);
        c.drawArc(rect.deflate(3), h.spin > 0 ? 0 : (h.combo == 1 ? start : a - sweep), sweep, false,
            _line(Colors.white.withValues(alpha: .9 * (1 - p * .5)), 5));
      }
      final hand = Offset(6 + cos(a) * 17, -42 + sin(a) * 17);
      _limb(c, const Offset(6, -49), Offset(8 + cos(a) * 6, -39 + sin(a) * 6), hand, 7, dark);
      c.save();
      c.translate(hand.dx, hand.dy);
      c.rotate(a);
      _shape(c, _poly([5, -4, 40, -4, 50, 0, 40, 4, 5, 4]), metal, const Color(0xff5d7884), 2);
      _shape(c, Path()..addRect(const Rect.fromLTWH(1, -9, 5, 18)), const Color(0xffffd77a), const Color(0xff7a5414), 1.5);
      c.drawLine(const Offset(-7, 0), const Offset(1, 0), _line(const Color(0xff5a3a20), 5));
      _glow(c, const Offset(30, 0), 14.0 + Save.sword * 2, metal, .25);
      c.restore();
    }
    if (h.block) {
      _shape(c, _poly([20, -70, 38, -66, 37, -32, 28, -17, 19, -32]), light, dark, 3);
      c.drawCircle(const Offset(28, -46), 6, _fill(const Color(0xff2fd0b0)));
      _glow(c, const Offset(28, -46), 34, const Color(0xff4fe8ff), .35);
    } else if (h.shoot == 0) {
      _shape(c, _oval(-14, -39, 18, 24), const Color(0xff5d7480), const Color(0xff1d2c36));
      c.drawCircle(const Offset(-14, -39), 3.5, _fill(const Color(0xffc9a04a)));
    }
    if (h.flash > 0) _glow(c, const Offset(0, -44), 55, Colors.red, h.flash * 4);
    c.restore();
    c.restore();
  }

  void _foe(Canvas c, Foe f, double t) {
    final fade = f.dead ? (1 - (f.t - .7)).clamp(0.0, 1.0) : 1.0;
    if (fade <= 0) return;
    _shadow(c, f.x, f.y, f.w * 1.4 * fade);
    c.save();
    c.translate(f.x, f.y);
    c.scale(f.dir.toDouble(), 1);
    if (fade < 1) c.saveLayer(Rect.fromLTRB(-260, -320, 260, 60), _fill(Color.fromRGBO(255, 255, 255, fade)));
    // حركة الجسم: تحضير الهجوم، الانقضاض، التأثر
    var lunge = 0.0, tilt = 0.0;
    if (f.st == St.windup) {
      lunge = -min(1.0, f.t * 4) * 12;
      tilt = -.12 * min(1.0, f.t * 4);
    } else if (f.st == St.attack) {
      lunge = sin(min(1.0, f.t / .4) * pi) * f.w * .22;
      tilt = .18 * sin(min(1.0, f.t / .4) * pi);
    } else if (f.st == St.hurt) {
      lunge = -8;
      tilt = -.16;
    }
    final death = f.dead ? Curves.easeIn.transform(min(1.0, f.t * 2)) : 0.0;
    final walk = sin(f.anim * 9);
    final swing = f.st == St.windup ? -min(1.0, f.t * 3) : (f.st == St.attack ? min(1.0, f.t * 8) : 0.0);
    switch (f.kind) {
      case Kind.imp:
        c.scale(1 + death * .5, 1 - death * .8);
        c.translate(lunge, 0);
        c.rotate(tilt);
        _imp(c, walk, swing, t);
      case Kind.spider:
        if (f.dead) {
          c.translate(0, -30 * death);
          c.scale(1, 1 - 2 * death * .8);
        }
        c.translate(lunge, f.st == St.attack ? -sin(min(1.0, f.t / .4) * pi) * 24 : 0);
        _spider(c, walk, t, f.st == St.windup);
      case Kind.brute:
      case Kind.boss:
        c.rotate(death * -pi / 2.1);
        c.translate(lunge, -death * 20);
        c.rotate(tilt);
        if (f.kind == Kind.boss) c.scale(1.65);
        _brute(c, walk, swing, t, f.kind == Kind.boss);
      case Kind.bone:
        c.translate(lunge, 0);
        _bone(c, walk, swing, t, death);
    }
    if (f.flash > 0) _glow(c, Offset(0, -f.h * .4), f.w * .6, Colors.white, min(1.0, f.flash * 5));
    if (fade < 1) c.restore();
    c.restore();
    if (!f.dead && f.stun > 0) {
      for (var i = 0; i < 3; i++) {
        _glow(c, Offset(f.x + cos(t * 7 + i * 2.1) * 22, f.y - f.h - 10 + sin(t * 7 + i * 2.1) * 5), 9, Colors.yellow, .9);
      }
    }
    if (!f.dead && f.st == St.windup) _glow(c, Offset(f.x, f.y - f.h - 16), 18, Colors.redAccent, .9);
    if (!f.dead && f.kind != Kind.boss && f.hp < f.maxHp) {
      final r = Rect.fromLTWH(f.x - 28, f.y - f.h - 14, 56, 6);
      c.drawRect(r.inflate(1.5), _fill(_ink));
      c.drawRect(Rect.fromLTWH(r.left, r.top, 56 * f.hp / f.maxHp, 6), _fill(const Color(0xffe23b3b)));
    }
  }

  void _imp(Canvas c, double walk, double swing, double t) {
    const a = Color(0xff6fd08a), b = Color(0xff15462f);
    _limb(c, const Offset(-7, -18), Offset(-12 - walk * 6, -9), Offset(-8 - walk * 10, -2), 6, b);
    _limb(c, const Offset(8, -18), Offset(13 + walk * 6, -9), Offset(10 + walk * 10, -2), 6, b);
    _shape(c, _oval(0, -26, 30, 28), a, b);
    _shape(c, _poly([-14, -50, -34, -66, -10, -60]), a, b);
    _shape(c, _poly([14, -50, 30, -70, 8, -62]), a, b);
    _shape(c, _oval(3, -47, 34, 28), a, b);
    _glow(c, const Offset(8, -50), 9, Colors.yellow, .9);
    _glow(c, const Offset(18, -50), 7, Colors.yellow, .9);
    _shape(c, _poly([4, -41, 19, -42, 15, -35, 7, -35]), _ink, _ink, 1);
    c.drawPath(_poly([7, -41, 10, -36, 12, -41]), _fill(Colors.white));
    final h = Offset(21 + swing * 12, -28 + swing * 8);
    _limb(c, const Offset(6, -30), const Offset(15, -22), h, 5, a);
    _shape(c, _poly([h.dx, h.dy, h.dx + 20, h.dy - 14, h.dx + 8, h.dy + 3]), Colors.white, const Color(0xff6a7a80), 1.5);
  }

  void _spider(Canvas c, double walk, double t, bool raise) {
    for (var i = 0; i < 4; i++) {
      final s = i.isEven ? walk : -walk;
      final x = -24.0 + i * 15;
      _limb(c, Offset(x * .4, -22), Offset(x * 1.5 - 5, -48 - s * 4), Offset(x * 2 + s * 6, raise && i == 3 ? -40 : -1), 4, const Color(0xff1d3a48));
    }
    _shape(c, _oval(-14, -27, 42, 36), const Color(0xff3d6c7c), const Color(0xff0a1a24));
    _shape(c, _poly([-18, -43, -12, -56, -8, -42]), const Color(0xffcfd8c8), const Color(0xff5a6050), 1.5);
    c.drawPath(_poly([-22, -33, -8, -27, -22, -19, -16, -27]), _fill(const Color(0xff49ffc0)));
    _shape(c, _oval(14, -24, 28, 24), const Color(0xff34596a), const Color(0xff0a1a24));
    for (final o in const [Offset(18, -29), Offset(25, -27), Offset(15, -23), Offset(23, -21)]) {
      _glow(c, o, 5, Colors.redAccent, 1);
    }
    c.drawPath(_poly([20, -15, 23, -4, 25, -15]), _fill(Colors.white));
    c.drawPath(_poly([27, -16, 32, -6, 31, -18]), _fill(Colors.white));
  }

  void _spike(Canvas c, double x, double y, double dx, double dy) {
    _shape(c, _poly([x - 8, y, x + dx, y + dy, x + 8, y + 3]), const Color(0xfffff3d8), const Color(0xff8a7654), 2);
  }

  void _brute(Canvas c, double walk, double swing, double t, bool boss) {
    final a = boss ? const Color(0xffd23038) : const Color(0xffdc4a4a);
    const b = Color(0xff4e0a16);
    const bone = Color(0xfff2ecd6), boneDark = Color(0xff7d786a);
    final br = sin(t * 3) * 2;
    final fibre = _line(const Color(0xffff9a8e).withValues(alpha: .75), 2);
    if (boss) _glow(c, const Offset(0, -75), 105, Colors.deepOrange, .22);
    _limb(c, const Offset(-20, -45), Offset(-34 - walk * 9, -26), Offset(-27 - walk * 16, -6), 21, b);
    // ذراع خلفية بمخالب
    final claw = Offset(-50, -34 + walk * 5);
    _limb(c, const Offset(-16, -84), const Offset(-56, -68), claw, 19, b);
    for (var i = 0; i < 3; i++) {
      _spike(c, claw.dx - 6 + i * 9, claw.dy + 3, -2, 20);
    }
    _limb(c, const Offset(18, -45), Offset(32 + walk * 9, -28), Offset(25 + walk * 16, -7), 22, a);
    _shape(c, _oval(30 + walk * 16, -5, 30, 12), bone, boneDark);
    for (var i = 0; i < 5; i++) {
      _spike(c, -40.0 + i * 13, -88 - i * 8 - br, -18.0 + i * 3, -25);
    }
    _shape(c, Path()
      ..moveTo(-24, -34)
      ..cubicTo(-62, -62, -62, -132 - br, 0, -134 - br)
      ..cubicTo(52, -132, 58, -86, 34, -52)
      ..quadraticBezierTo(14, -26, -24, -34)
      ..close(), a, b, 3.5);
    // ألياف العضلات
    for (var i = 0; i < 6; i++) {
      c.drawPath(Path()
        ..moveTo(-44 + i * 5.0, -62 - i * 11.0)
        ..quadraticBezierTo(-6, -92 - i * 8.0, 34 - i * 2.0, -66 - i * 9.0), fibre);
    }
    // أضلاع وعظام الحوض
    for (var i = 0; i < 3; i++) {
      c.drawArc(Rect.fromLTWH(-10, -72.0 + i * 11, 40, 17), .2, 2.4, false, _line(_ink, 7));
      c.drawArc(Rect.fromLTWH(-10, -72.0 + i * 11, 40, 17), .2, 2.4, false, _line(bone, 4));
    }
    _shape(c, _poly([-26, -42, 30, -44, 18, -28, 8, -36, -2, -24, -12, -35, -22, -28]), bone, boneDark);
    // رأس الجمجمة
    _shape(c, _poly([14, -126, -8, -150, 28, -136]), bone, boneDark);
    _shape(c, _poly([44, -134, 66, -160, 56, -122]), bone, boneDark);
    _shape(c, _oval(34, -112 - br, 48, 44), bone, boneDark, 3);
    final open = swing.abs() * 9;
    _shape(c, _poly([22, -98, 56, -100, 52, -80 + open, 28, -80 + open]), const Color(0xff1c0206), _ink);
    _shape(c, _poly([22, -86 + open, 55, -88 + open, 50, -75 + open, 28, -75 + open]), bone, boneDark, 2);
    for (var i = 0; i < 4; i++) {
      c.drawPath(_poly([24.0 + i * 8, -98, 28.0 + i * 8, -88, 31.0 + i * 8, -99]), _fill(bone));
      c.drawPath(_poly([25.0 + i * 7, -86 + open, 28.0 + i * 7, -94 + open, 31.0 + i * 7, -86 + open]), _fill(bone));
    }
    _shape(c, _poly([24, -121, 39, -113, 33, -104, 24, -108]), _ink, _ink, 1);
    _shape(c, _poly([45, -113, 57, -119, 56, -106, 48, -104]), _ink, _ink, 1);
    _glow(c, const Offset(32, -111), 8, Colors.redAccent, .9);
    _glow(c, const Offset(51, -111), 7, Colors.redAccent, .9);
    // الذراع الأمامية ونصل العظم العملاق
    final hand = swing < 0 ? Offset(30 + swing * 30, -76 + swing * 70) : Offset(58 + swing * 18, -72 + swing * 30);
    final elbow = Offset((8 + hand.dx) / 2 + 12, min(-108.0, hand.dy - 30));
    _limb(c, const Offset(4, -104), elbow, hand, 24, a);
    c.drawLine(const Offset(10, -108), elbow, fibre);
    c.drawLine(elbow, hand, fibre);
    _spike(c, elbow.dx, elbow.dy - 8, 6, -28);
    _spike(c, elbow.dx + 8, elbow.dy, 24, -12);
    c.save();
    c.translate(hand.dx, hand.dy);
    c.rotate(swing < 0 ? swing * 2.4 : swing * .3);
    _shape(c, Path()
      ..moveTo(-8, -6)
      ..cubicTo(34, 4, 30, 54, -30, 70)
      ..cubicTo(2, 40, 2, 18, -12, 8)
      ..close(), bone, boneDark, 3);
    c.drawPath(Path()
      ..moveTo(2, 4)
      ..quadraticBezierTo(18, 38, -22, 66), _line(boneDark, 2));
    _shape(c, _oval(-2, 0, 28, 24), a, b, 3);
    c.restore();
    _shape(c, _oval(-4, -108, 38, 30), bone, boneDark);
    _spike(c, -12, -118, -14, -24);
    _spike(c, 4, -120, 4, -26);
  }

  void _bone(Canvas c, double walk, double swing, double t, double death) {
    const a = Color(0xfff0ead2), b = Color(0xff6c705e);
    // تتناثر العظام عند الموت
    Offset p(double x, double y, int i) => Offset(x + death * ((i % 5) - 2) * 18, y + (-9 - y) * death);
    for (var i = 0; i < 7; i++) {
      final o = p(-30 - i * 10.0, -42 - sin(t * 4 + i * .7) * 6 + i * 3, i);
      _shape(c, _oval(o.dx, o.dy, 17 - i * 1.5, 14.0 - i), a, b, 1.5);
    }
    for (var i = 0; i < 2; i++) {
      final x = -18.0 + i * 34, s = i == 0 ? walk : -walk;
      _limb(c, p(x, -45, i), p(x - 12 + s * 8, -25, i + 1), p(x + s * 14, -3, i + 2), 7, a);
    }
    final flap = sin(t * 4) * 12;
    final wing = [p(-8, -70, 1), p(-34, -125 - flap, 3), p(-74, -112 - flap, 0)];
    c.drawPath(
        _poly([wing[0].dx, wing[0].dy, wing[1].dx, wing[1].dy, wing[2].dx, wing[2].dy, -52, -84, -42, -92, -30, -68]),
        _fill(const Color(0xff1f8a78).withValues(alpha: .6 * (1 - death))));
    _limb(c, wing[0], wing[1], wing[2], 5, a);
    _limb(c, p(-30, -46, 2), p(-6, -66, 3), p(18, -64, 4), 9, a);
    for (var i = 0; i < 5; i++) {
      final x = -22.0 + i * 10;
      c.drawArc(Rect.fromLTWH(x - 6 + death * i * 6, -64 + death * 50, 20, 34), -.2, 2.6, false, _line(a, 4));
    }
    _glow(c, p(2, -48, 0), 28, const Color(0xff35f2c0), .8 * (1 - death));
    final head = p(48 + swing * 10, -104 - swing * 6, 4);
    _limb(c, p(18, -64, 4), p(38, -76, 1), head, 8, a);
    final h = head.dx, v = head.dy, jaw = swing.abs() * 12;
    _shape(c, _poly([h - 14, v - 12, h + 8, v - 16, h + 38, v - 2, h + 34, v + 5, h - 8, v + 6]), a, b);
    _shape(c, _poly([h - 8, v + 8, h + 30, v + 8 + jaw, h + 26, v + 15 + jaw, h - 6, v + 16]), a, b);
    _shape(c, _poly([h - 8, v - 12, h - 34, v - 32, h + 2, v - 15]), a, b, 1.5);
    for (var i = 0; i < 4; i++) {
      c.drawPath(_poly([h + 6 + i * 7, v + 3, h + 9 + i * 7, v + 11, h + 12 + i * 7, v + 3]), _fill(a));
    }
    c.drawCircle(Offset(h + 2, v - 5), 6, _fill(_ink));
    _glow(c, Offset(h + 3, v - 5), 11, const Color(0xff4affd0), 1 - death);
    if (swing < 0) _glow(c, Offset(h + 34, v + 8), -swing * 30, Colors.orange, .9);
  }
}
