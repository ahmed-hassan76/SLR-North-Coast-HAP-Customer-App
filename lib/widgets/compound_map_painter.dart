import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/map_places.dart';

/// Draws the Swan Lake compound as a clean app map (no picture):
/// sea and beach, compound outline, zones with building blocks,
/// crystal lagoons, roads and the coastal road.
/// Drawn in masterplan coordinates (668 x 940) and scaled to [size],
/// so it stays sharp at any zoom.
class CompoundMapPainter extends CustomPainter {
  const CompoundMapPainter();

  // Palette (warm, brand-friendly).
  static const _desert = Color(0xFFEBDDC4);
  static const _ground = Color(0xFFDDE8CB);
  static const _beach = Color(0xFFF5E9D0);
  static const _seaDeep = Color(0xFF0D5C86);
  static const _seaShallow = Color(0xFF48A9C9);
  static const _water = Color(0xFF7FCBE0);
  static const _waterEdge = Color(0xFFB9E3EE);
  static const _homes = Color(0xFFF1E6D6);
  static const _homesEdge = Color(0xFFDCC7AC);
  static const _block = Color(0xFFE2CFB5);
  static const _leisure = Color(0xFFD6E8F0);
  static const _services = Color(0xFFE6E2F4);
  static const _servicesBlock = Color(0xFFCFC8EA);
  static const _roadCasing = Color(0xFFCDBFA9);
  static const _palm = Color(0xFF8DB37A);

  static Path _poly(List<Offset> pts) => Path()..addPolygon(pts, true);

  static final _boundary = _poly(const [
    Offset(30, 120),
    Offset(625, 20),
    Offset(640, 330),
    Offset(480, 335),
    Offset(483, 405),
    Offset(640, 450),
    Offset(625, 590),
    Offset(575, 590),
    Offset(575, 735),
    Offset(415, 735),
    Offset(430, 880),
    Offset(270, 860),
    Offset(30, 830),
  ]);

  // Zones: (outline, fill, block colour, block size, gap)
  static final _homeZones = <Path>[
    _poly(const [
      Offset(45, 135),
      Offset(290, 118),
      Offset(292, 430),
      Offset(115, 440),
      Offset(75, 300),
    ]),
    _poly(const [
      Offset(112, 455),
      Offset(292, 452),
      Offset(292, 672),
      Offset(92, 680),
    ]),
    _poly(const [
      Offset(62, 688),
      Offset(288, 692),
      Offset(285, 748),
      Offset(60, 750),
    ]),
    _poly(const [
      Offset(332, 205),
      Offset(470, 200),
      Offset(632, 205),
      Offset(638, 325),
      Offset(345, 335),
    ]),
    _poly(const [
      Offset(425, 560),
      Offset(622, 560),
      Offset(622, 588),
      Offset(570, 590),
      Offset(570, 700),
      Offset(420, 700),
    ]),
    _poly(const [
      Offset(240, 118),
      Offset(300, 112),
      Offset(300, 150),
      Offset(240, 155),
    ]),
  ];

  static final _leisureZones = <Path>[
    _poly(const [
      Offset(440, 58),
      Offset(622, 28),
      Offset(634, 190),
      Offset(452, 198),
    ]), // hotel
    _poly(const [
      Offset(338, 360),
      Offset(440, 358),
      Offset(445, 428),
      Offset(335, 430),
    ]), // clubhouse
  ];

  static final _serviceZones = <Path>[
    _poly(const [
      Offset(58, 755),
      Offset(272, 758),
      Offset(270, 830),
      Offset(52, 822),
    ]), // commercial
    _poly(const [
      Offset(318, 700),
      Offset(425, 698),
      Offset(428, 842),
      Offset(322, 842),
    ]), // mixed use
    _poly(const [
      Offset(436, 704),
      Offset(566, 704),
      Offset(566, 732),
      Offset(436, 732),
    ]), // utilities
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / mapReferenceSize.width,
      size.height / mapReferenceSize.height,
    );
    const w = 668.0, h = 940.0;
    final fill = Paint();

    // Desert all around.
    canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), fill..color = _desert);
    _dunes(canvas);

    // Sea and shoreline.
    final shore = Path()
      ..moveTo(0, 108)
      ..cubicTo(180, 98, 360, 72, 668, 6)
      ..lineTo(668, 0)
      ..lineTo(0, 0)
      ..close();
    final beach = Path()
      ..moveTo(0, 108)
      ..cubicTo(180, 98, 360, 72, 668, 6)
      ..lineTo(668, 46)
      ..cubicTo(400, 100, 200, 128, 0, 140)
      ..close();
    canvas.drawPath(beach, fill..color = _beach);
    canvas.drawPath(
      shore,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_seaDeep, _seaShallow],
        ).createShader(const Rect.fromLTWH(0, 0, w, 110)),
    );
    final foam = Path()
      ..moveTo(0, 108)
      ..cubicTo(180, 98, 360, 72, 668, 6);
    canvas.drawPath(
      foam,
      Paint()
        ..color = Colors.white.withValues(alpha: .85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawPath(
      foam.shift(const Offset(0, -7)),
      Paint()
        ..color = Colors.white.withValues(alpha: .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _label(
      canvas,
      'Mediterranean Sea',
      const Offset(140, 40),
      13,
      Colors.white.withValues(alpha: .85),
      italic: true,
    );

    // Compound ground and outline.
    canvas.drawPath(_boundary, fill..color = _ground);

    // Zones with building blocks.
    for (final z in _homeZones) {
      _zone(canvas, z, _homes, _homesEdge, _block, 11, 6);
    }
    for (final z in _leisureZones) {
      _zone(
        canvas,
        z,
        _leisure,
        const Color(0xFFB8D4E2),
        const Color(0xFFC3DAE6),
        0,
        0,
      );
    }
    for (final z in _serviceZones) {
      _zone(
        canvas,
        z,
        _services,
        const Color(0xFFCFC8EA),
        _servicesBlock,
        16,
        7,
      );
    }

    // Lagoons.
    _lagoons(canvas);

    // Feature buildings.
    _buildings(canvas);

    // Roads.
    _roads(canvas);

    // Palms along the boulevard.
    final palm = Paint()..color = _palm;
    for (var y = 150.0; y < 820; y += 22) {
      final t = (y - 150) / 670;
      final x = 300 + t * -7 + (y > 437 ? 0 : 0);
      canvas.drawCircle(Offset(x - 12, y), 3.2, palm);
      canvas.drawCircle(Offset(x + 12, y + 11), 3.2, palm);
    }

    // Compound fence line.
    canvas.drawPath(
      _boundary,
      Paint()
        ..color = const Color(0xFF6E9A86)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // International Coastal Road along the bottom.
    final road = Path()
      ..moveTo(0, 878)
      ..cubicTo(220, 872, 440, 884, 668, 878);
    canvas.drawPath(
      road,
      Paint()
        ..color = const Color(0xFF9AA0A6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26,
    );
    final dash = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.6;
    for (var x = 6.0; x < w; x += 22) {
      canvas.drawLine(Offset(x, 878), Offset(x + 11, 878), dash);
    }
    _label(
      canvas,
      'International Coastal Road',
      const Offset(470, 900),
      11,
      const Color(0xFF6B6F75),
    );
    // Gate connector.
    canvas.drawLine(
      const Offset(293, 830),
      const Offset(293, 866),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 10,
    );

    canvas.restore();
  }

  void _zone(
    Canvas canvas,
    Path zone,
    Color fillC,
    Color edge,
    Color block,
    double cell,
    double gap,
  ) {
    canvas.drawPath(zone, Paint()..color = fillC);
    if (cell > 0) {
      canvas.save();
      canvas.clipPath(zone);
      final b = zone.getBounds();
      final p = Paint()..color = block;
      var row = 0;
      for (var y = b.top + 4; y < b.bottom; y += cell + gap, row++) {
        final shift = row.isOdd ? (cell + gap) / 2 : 0.0;
        for (var x = b.left + 4 + shift; x < b.right; x += cell + gap) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, cell, cell * .72),
              const Radius.circular(2),
            ),
            p,
          );
        }
      }
      canvas.restore();
    }
    canvas.drawPath(
      zone,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  void _lagoons(Canvas canvas) {
    final water = Paint()..color = _water;
    final edge = Paint()
      ..color = _waterEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    // Island lagoon ring with the island in the middle.
    final ring = Rect.fromCenter(
      center: const Offset(472, 488),
      width: 250,
      height: 130,
    );
    final island = Rect.fromCenter(
      center: const Offset(478, 487),
      width: 160,
      height: 76,
    );
    canvas.drawOval(ring, water);
    canvas.drawOval(ring, edge);
    canvas.drawOval(island, Paint()..color = _homes);
    canvas.save();
    canvas.clipPath(Path()..addOval(island.deflate(4)));
    final blk = Paint()..color = _block;
    for (var y = island.top + 6; y < island.bottom; y += 15) {
      for (var x = island.left + 6; x < island.right; x += 15) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, 10, 7),
            const Radius.circular(2),
          ),
          blk,
        );
      }
    }
    canvas.restore();
    canvas.drawOval(
      island,
      Paint()
        ..color = _homesEdge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    // Bridge to the island.
    canvas.drawLine(
      const Offset(384, 528),
      const Offset(418, 526),
      Paint()
        ..color = const Color(0xFFBFA98A)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    // Hotel lagoon.
    final hotel = Rect.fromCenter(
      center: const Offset(540, 150),
      width: 130,
      height: 62,
    );
    canvas.drawOval(hotel, water);
    canvas.drawOval(hotel, edge);

    // Smaller lagoons between the villas.
    for (final (c, rx, ry, rot) in const [
      (Offset(250, 250), 36.0, 10.0, -1.0),
      (Offset(128, 262), 28.0, 8.0, -.3),
      (Offset(262, 372), 30.0, 8.0, -.9),
      (Offset(175, 612), 30.0, 8.0, .1),
      (Offset(195, 722), 42.0, 8.0, 0.0),
      (Offset(380, 260), 26.0, 8.0, -.4),
    ]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(rot);
      final r = Rect.fromCenter(
        center: Offset.zero,
        width: rx * 2,
        height: ry * 2,
      );
      canvas.drawOval(r, water);
      canvas.drawOval(r, edge..strokeWidth = 2);
      canvas.restore();
    }
  }

  void _buildings(Canvas canvas) {
    RRect rr(double l, double t, double r, double b) =>
        RRect.fromLTRBR(l, t, r, b, const Radius.circular(4));
    final building = Paint()..color = const Color(0xFFCBB89C);
    final roof = Paint()
      ..color = const Color(0xFFAE9877)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Clubhouse with its pool.
    canvas.drawRRect(rr(348, 372, 412, 398), building);
    canvas.drawRRect(rr(348, 372, 412, 398), roof);
    canvas.drawRRect(rr(392, 404, 432, 420), Paint()..color = _water);

    // Hotel blocks around the hotel lagoon.
    for (final r in [
      rr(470, 80, 520, 98),
      rr(540, 70, 600, 88),
      rr(590, 100, 612, 160),
      rr(470, 175, 520, 192),
      rr(450, 110, 466, 160),
    ]) {
      canvas.drawRRect(r, building);
      canvas.drawRRect(r, roof);
    }

    // Courts.
    final courtLine = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final c1 = rr(332, 580, 378, 610), c2 = rr(332, 616, 378, 646);
    canvas.drawRRect(c1, Paint()..color = const Color(0xFF4D86B8));
    canvas.drawRRect(c2, Paint()..color = const Color(0xFFC27A5B));
    canvas.drawRRect(c1.deflate(3), courtLine);
    canvas.drawRRect(c2.deflate(3), courtLine);
    canvas.drawLine(const Offset(355, 583), const Offset(355, 607), courtLine);
    canvas.drawLine(const Offset(355, 619), const Offset(355, 643), courtLine);

    // Commercial strip and its parking.
    final shop = Paint()..color = _servicesBlock;
    canvas.drawRRect(rr(70, 760, 252, 786), shop);
    final park = Paint()
      ..color = const Color(0xFFD9D6E2)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rr(66, 792, 262, 824), park);
    final stripe = Paint()
      ..color = Colors.white
      ..strokeWidth = 1;
    for (var x = 72.0; x < 258; x += 8) {
      canvas.drawLine(Offset(x, 794), Offset(x, 806), stripe);
      canvas.drawLine(Offset(x, 810), Offset(x, 822), stripe);
    }

    // Mixed use towers.
    for (final r in [
      rr(330, 712, 398, 740),
      rr(350, 752, 418, 790),
      rr(332, 800, 395, 832),
    ]) {
      canvas.drawRRect(r, shop);
      canvas.drawRRect(r, roof..color = const Color(0xFFB2A9DA));
    }
  }

  void _roads(Canvas canvas) {
    final segs = mapRoadSegments;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Casing first, then the road surface, so joins look clean.
    for (final s in segs) {
      canvas.drawLine(s.a, s.b, stroke(_roadCasing, s.main ? 15 : 9));
    }
    for (final s in segs) {
      canvas.drawLine(s.a, s.b, stroke(Colors.white, s.main ? 12 : 6.5));
    }
    // Green median on the boulevard.
    for (final s in segs.where((s) => s.main)) {
      canvas.drawLine(s.a, s.b, stroke(_palm.withValues(alpha: .8), 2.2));
    }
    // Roundabouts.
    for (final c in mapRoundabouts) {
      canvas.drawCircle(c, 13, Paint()..color = _roadCasing);
      canvas.drawCircle(c, 11.5, Paint()..color = Colors.white);
      canvas.drawCircle(c, 6, Paint()..color = _palm);
    }
  }

  void _dunes(Canvas canvas) {
    final rnd = math.Random(3);
    final p = Paint()..color = const Color(0xFFE3D2B5);
    for (var i = 0; i < 70; i++) {
      final c = Offset(rnd.nextDouble() * 668, 120 + rnd.nextDouble() * 760);
      canvas.drawOval(
        Rect.fromCenter(
          center: c,
          width: 18 + rnd.nextDouble() * 26,
          height: 4 + rnd.nextDouble() * 4,
        ),
        p,
      );
    }
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at,
    double size,
    Color color, {
    bool italic = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          color: color,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(CompoundMapPainter oldDelegate) => false;
}
