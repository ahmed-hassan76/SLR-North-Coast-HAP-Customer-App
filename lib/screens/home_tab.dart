import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_feature_registry.dart';
import '../config/customer_support_config.dart';
import '../data/home_sample_data.dart';
import '../models/resident.dart';
import '../services/weather_service.dart';
import '../theme/portal_theme.dart';
import '../services/request_center.dart';
import 'notifications_screen.dart';

// Warm sunlight accent used on the sea header.
const _sunGlow = Color(0xFFF1D7B0);

/// Home tab: a live North Coast sea header (sky follows the time of day,
/// animated waves end on a sand shore), then My Unit, quick actions,
/// and the next installment.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.resident});
  final Resident resident;
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with SingleTickerProviderStateMixin {
  late final AnimationController _waves = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat();

  final _weather = WeatherService.instance;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _weather
      ..addListener(_refresh)
      ..start();
    // Re-check the time of day every minute so the sky follows the clock.
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _clock?.cancel();
    _weather.removeListener(_refresh);
    _waves.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _waves.isAnimating) _waves.stop();
    final live = _weather.current;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: hapCanvas,
        body: SingleChildScrollView(
          child: Column(
            children: [
              _SeaHeader(
                animation: _waves,
                name: widget.resident.name,
                live: live,
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 18),
                        const _SectionTitle('Quick actions'),
                        const SizedBox(height: 14),
                        const _QuickActions(),
                        const SizedBox(height: 24),
                        _UnitCard(
                          unit: sampleUnit,
                          waves: _waves,
                          phase: live.phase,
                        ),
                        const SizedBox(height: 28),
                        const _PaymentCard(installment: sampleInstallment),
                      ],
                    ),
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

// ───────────────────────── Sea header ─────────────────────────

String _greeting(DateTime t) {
  if (t.hour >= 5 && t.hour < 12) return 'Good morning,';
  if (t.hour >= 12 && t.hour < 17) return 'Good afternoon,';
  return 'Good evening,';
}

IconData _weatherIcon(LiveWeather w, DayPhase p) {
  final night = p == DayPhase.night;
  if (w.isStormy) return Icons.thunderstorm_outlined;
  if (w.isRainy) return Icons.umbrella_outlined;
  if (w.isFoggy || w.weatherCode == 3) return Icons.cloud_outlined;
  if (w.weatherCode == 2) {
    return night ? Icons.nights_stay_outlined : Icons.wb_cloudy_outlined;
  }
  return night ? Icons.nightlight_outlined : Icons.wb_sunny_outlined;
}

/// The rendered sky-and-sea scenes (assets/images/sky), 412 x 360 logical.
const _sceneSize = Size(412, 360);
const _sceneHorizon = 0.80; // horizon height as a fraction of the scene

/// Where the sun or moon sits in each scene (fraction of the scene).
Offset _sceneLight(DayPhase p) => switch (p) {
  DayPhase.morning => const Offset(.80, .34),
  DayPhase.afternoon => const Offset(.84, .13),
  DayPhase.golden => const Offset(.86, .745),
  DayPhase.night => const Offset(.80, .30),
};

String _sceneAsset(DayPhase p, bool overcast) {
  final name = switch (p) {
    DayPhase.morning => 'morning',
    DayPhase.afternoon => 'afternoon',
    DayPhase.golden => 'golden',
    DayPhase.night => 'night',
  };
  return 'assets/images/sky/${name}_${overcast ? 'cloudy' : 'clear'}.jpg';
}

class _SeaHeader extends StatelessWidget {
  const _SeaHeader({
    required this.animation,
    required this.name,
    required this.live,
  });
  final Animation<double> animation;
  final String name;
  final LiveWeather live;

  @override
  Widget build(BuildContext context) {
    final now = live.resortNow;
    final phase = live.phase;
    final sea = live.sea;
    final top = MediaQuery.paddingOf(context).top;
    final rainy = live.isRainy || live.isStormy;
    final overcast =
        live.cloudCover >= 60 || live.weatherCode == 3 || rainy || live.isFoggy;
    final warmText = phase == DayPhase.night || phase == DayPhase.golden;
    const textShadow = [Shadow(color: Color(0x59000000), blurRadius: 12)];
    final asset = _sceneAsset(phase, overcast);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: SizedBox(
        height: top + 290,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Realistic scene for the time of day and sky; cross-fades
            // when either changes.
            AnimatedSwitcher(
              duration: const Duration(seconds: 2),
              switchInCurve: Curves.easeInOut,
              switchOutCurve: Curves.easeInOut,
              layoutBuilder: (current, previous) => Stack(
                fit: StackFit.expand,
                children: [...previous, ?current],
              ),
              child: Image.asset(
                asset,
                key: ValueKey(asset),
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
              ),
            ),
            // Live touches: sparkles on the water, twinkling stars,
            // rain and fog from the current weather.
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: animation,
                builder: (_, _) => CustomPaint(
                  painter: _LiveScenePainter(
                    t: animation.value,
                    light: _sceneLight(phase),
                    night: phase == DayPhase.night,
                    sparkle: !overcast,
                    rainy: rainy,
                    foggy: live.isFoggy,
                  ),
                ),
              ),
            ),
            // Soft shade behind the text so it reads on bright skies.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0x47000000), Color(0x00000000)],
                  stops: [0.0, 0.75],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x40000000), Color(0x00000000)],
                  stops: [0.0, 0.35],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(22, top + 16, 22, 52),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        label: 'Hassan Allam Properties',
                        image: true,
                        excludeSemantics: true,
                        child: Image.asset(
                          'assets/images/hap_logo_white.png',
                          height: 30,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                      const Spacer(),
                      const _NotificationBell(),
                    ],
                  ),
                  const Spacer(),
                  // Debug builds: long-press to preview each time of day.
                  GestureDetector(
                    onLongPress: kDebugMode
                        ? () {
                            final label = WeatherService.instance
                                .cycleDebugPhase();
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(label),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                          }
                        : null,
                    child: Text(
                      _greeting(now),
                      style: TextStyle(
                        fontFamily: hapHeadlineFont,
                        fontSize: 18,
                        letterSpacing: 1.5,
                        color: warmText ? _sunGlow : Colors.white,
                        shadows: textShadow,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Semantics(
                    header: true,
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontFamily: hapHeadlineFont,
                        fontSize: 32,
                        height: 1.1,
                        letterSpacing: 1,
                        color: Colors.white,
                        shadows: textShadow,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Semantics(
                      label:
                          '${sea.condition}, ${sea.airTemp} degrees. '
                          'Sea ${sea.seaTemp} degrees. ${_flagShort(sea.flag)}.',
                      excludeSemantics: true,
                      child: _GlassChip(
                        children: [
                          Icon(
                            _weatherIcon(live, phase),
                            size: 16,
                            color: _sunGlow,
                          ),
                          const SizedBox(width: 6),
                          Text('${sea.airTemp}°', style: _chipNumber),
                          const SizedBox(width: 12),
                          Container(
                            width: 1,
                            height: 14,
                            color: Colors.white24,
                          ),
                          const SizedBox(width: 12),
                          const Icon(Icons.waves, size: 16, color: _sunGlow),
                          const SizedBox(width: 6),
                          Text('Sea ${sea.seaTemp}°', style: _chipNumber),
                          const SizedBox(width: 12),
                          Container(
                            width: 1,
                            height: 14,
                            color: Colors.white24,
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            Icons.flag,
                            size: 16,
                            color: _flagColor(sea.flag),
                          ),
                          const SizedBox(width: 6),
                          Text(_flagShort(sea.flag), style: _chipText),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _chipNumber = TextStyle(
  fontFamily: hapNumberFont,
  fontSize: 13,
  fontWeight: FontWeight.w600,
  color: Colors.white,
);
const _chipText = TextStyle(
  fontFamily: hapFont,
  fontSize: 13,
  fontWeight: FontWeight.w600,
  color: Colors.white,
);

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: .22)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }
}

Color _flagColor(BeachFlag f) => switch (f) {
  BeachFlag.green => const Color(0xFF5DBB63),
  BeachFlag.yellow => const Color(0xFFF2C94C),
  BeachFlag.red => hapMelon,
};

String _flagShort(BeachFlag f) => switch (f) {
  BeachFlag.green => 'Green flag',
  BeachFlag.yellow => 'Yellow flag',
  BeachFlag.red => 'Red flag',
};

/// Subtle live effects drawn over the scene image, lined up with it.
class _LiveScenePainter extends CustomPainter {
  _LiveScenePainter({
    required this.t,
    required this.light,
    required this.night,
    required this.sparkle,
    required this.rainy,
    required this.foggy,
  });
  final double t; // 0..1, loops
  final Offset light; // sun/moon position in the scene (fractions)
  final bool night;
  final bool sparkle;
  final bool rainy;
  final bool foggy;

  @override
  void paint(Canvas canvas, Size size) {
    // Same mapping as Image(fit: cover, alignment: topCenter).
    final s = math.max(
      size.width / _sceneSize.width,
      size.height / _sceneSize.height,
    );
    final dx = (size.width - _sceneSize.width * s) / 2;
    Offset map(double fx, double fy) =>
        Offset(dx + fx * _sceneSize.width * s, fy * _sceneSize.height * s);
    final horizon = map(0, _sceneHorizon).dy;
    final lightX = map(light.dx, 0).dx;

    // Glints dancing on the light path across the water.
    if (sparkle && horizon < size.height) {
      final rnd = math.Random(21);
      final glint = Paint()
        ..color = (night ? const Color(0xFFE3ECF8) : const Color(0xFFFFF6DE));
      for (var i = 0; i < 34; i++) {
        final depth = math
            .pow(rnd.nextDouble(), 1.4)
            .toDouble(); // 0 far → 1 near
        final y = horizon + 3 + depth * (size.height - horizon - 3);
        final spread = 6 + depth * size.width * (night ? .06 : .1);
        final x = lightX + (rnd.nextDouble() * 2 - 1) * spread;
        final on = math.max(
          0.0,
          math.sin((t * 3 + rnd.nextDouble()) * 2 * math.pi),
        );
        final a = math.pow(on, 6).toDouble();
        if (a < .02) continue;
        final r = .6 + depth * 1.6;
        glint.color = glint.color.withValues(alpha: a * .9);
        canvas.drawCircle(Offset(x, y), r, glint);
        canvas.drawLine(
          Offset(x - r * 3, y),
          Offset(x + r * 3, y),
          glint..strokeWidth = .6,
        );
      }
    }

    // A few stars that twinkle on top of the night sky.
    if (night && sparkle) {
      final rnd = math.Random(4);
      for (var i = 0; i < 14; i++) {
        final p = Offset(
          rnd.nextDouble() * size.width,
          rnd.nextDouble() * horizon * .8,
        );
        final tw = .5 + .5 * math.sin((t * 2 + rnd.nextDouble()) * 2 * math.pi);
        canvas.drawCircle(
          p,
          .7 + rnd.nextDouble() * .6,
          Paint()..color = Colors.white.withValues(alpha: .25 + .55 * tw),
        );
      }
    }

    if (foggy) {
      final rect = Offset.zero & size;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: .08),
              Colors.white.withValues(alpha: .38),
            ],
          ).createShader(rect),
      );
    }

    // Fine, fast rain with varied streak lengths.
    if (rainy) {
      final rnd = math.Random(3);
      final rain = Paint()..strokeCap = StrokeCap.round;
      for (var i = 0; i < 110; i++) {
        final x0 = rnd.nextDouble() * (size.width + 60);
        final len = 9 + rnd.nextDouble() * 14;
        final speed = 7 + rnd.nextDouble() * 3;
        final y =
            (rnd.nextDouble() * size.height +
                    t * size.height * speed.roundToDouble()) %
                (size.height + len) -
            len;
        final x = x0 - (y / size.height) * 24;
        rain
          ..color = Colors.white.withValues(alpha: .10 + rnd.nextDouble() * .18)
          ..strokeWidth = .7 + rnd.nextDouble() * .6;
        canvas.drawLine(Offset(x, y), Offset(x - len * .22, y + len), rain);
      }
    }
  }

  @override
  bool shouldRepaint(_LiveScenePainter old) =>
      old.t != t ||
      old.light != light ||
      old.night != night ||
      old.sparkle != sparkle ||
      old.rainy != rainy ||
      old.foggy != foggy;
}

// ───────────────────────── Shared ─────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Row(
        children: [
          Container(width: 18, height: 2, color: hapWarmGrey),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: hapFont,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.4,
                color: hapNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared rounded card with a soft shadow.
class _Card extends StatelessWidget {
  const _Card({required this.child}) : color = Colors.white;
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: hapNavy.withValues(alpha: .08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ───────────────────────── My Unit ─────────────────────────

/// My unit card colours for each part of the day. All keep white text
/// readable (contrast 4.5:1 or better).
List<Color> _unitCardColors(DayPhase p) => switch (p) {
  DayPhase.morning => const [Color(0xFF1D5A91), Color(0xFF286699)],
  DayPhase.afternoon => const [Color(0xFF123F73), Color(0xFF22659F)],
  DayPhase.golden => const [Color(0xFF2B2A57), Color(0xFF6B4566)],
  DayPhase.night => const [hapNavy, Color(0xFF0A2C55)],
};

class _UnitCard extends StatefulWidget {
  const _UnitCard({
    required this.unit,
    required this.waves,
    required this.phase,
  });
  final ResidentUnit unit;
  final Animation<double> waves;
  final DayPhase phase;
  @override
  State<_UnitCard> createState() => _UnitCardState();
}

class _UnitCardState extends State<_UnitCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final unit = widget.unit;
    final total = unit.stages.length;
    // Sand accent: brand Warm Grey at night, a lighter sand on the brighter
    // daytime blues so labels stay readable.
    final accent = widget.phase == DayPhase.night
        ? hapWarmGrey
        : const Color(0xFFE6CFAF);
    final next = unit.current;

    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(
        children: [
          // Card colour follows the time of day, like the header above it,
          // and eases into the new colour when the time of day changes.
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(seconds: 2),
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _unitCardColors(widget.phase),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _unitCardColors(widget.phase).first
                        .withValues(alpha: .25),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
            ),
          ),
          // Faint moving waves along the bottom of the card.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 70,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: widget.waves,
                builder: (_, _) => CustomPaint(
                  painter: _CardWavesPainter(t: widget.waves.value),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.villa_outlined, size: 16, color: accent),
                    const SizedBox(width: 8),
                    Text(
                      'MY UNIT',
                      style: TextStyle(
                        fontFamily: hapFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2.6,
                        color: accent,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${unit.completed} of $total steps',
                        style: const TextStyle(
                          fontFamily: hapNumberFont,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  unit.code,
                  style: const TextStyle(
                    fontFamily: hapHeadlineFont,
                    fontSize: 28,
                    letterSpacing: 1.2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${unit.type}  ·  ${unit.area}  ·  ${unit.project}',
                  style: TextStyle(
                    fontFamily: hapFont,
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.white.withValues(alpha: .7),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    for (var i = 0; i < total; i++) ...[
                      if (i > 0) const SizedBox(width: 5),
                      Expanded(
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: unit.stages[i].done
                                ? hapWarmGrey
                                : Colors.white.withValues(alpha: .15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),
                if (next != null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .08),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: .2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.schedule, color: accent, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Next: ${next.title}',
                                style: const TextStyle(
                                  fontFamily: hapFont,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              if (next.date != null)
                                Text(
                                  next.date!,
                                  style: TextStyle(
                                    fontFamily: hapFont,
                                    fontSize: 12.5,
                                    color: Colors.white.withValues(alpha: .65),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _expanded
                      ? Padding(
                          padding: const EdgeInsets.only(top: 18),
                          child: _Timeline(stages: unit.stages),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    style: TextButton.styleFrom(
                      foregroundColor: accent,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      textStyle: const TextStyle(
                        fontFamily: hapFont,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    iconAlignment: IconAlignment.end,
                    icon: Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                    ),
                    label: Text(_expanded ? 'Hide steps' : 'View all steps'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardWavesPainter extends CustomPainter {
  _CardWavesPainter({required this.t});
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final phase = t * 2 * math.pi;
    for (final (base, amp, len, speed, alpha) in [
      (size.height * .45, 6.0, size.width * .8, 1.0, .05),
      (size.height * .7, 7.0, size.width * 1.1, -1.3, .06),
    ]) {
      final path = Path()..moveTo(0, size.height);
      for (double x = 0; x <= size.width + 6; x += 6) {
        path.lineTo(
          x,
          base + amp * math.sin(x / len * 2 * math.pi + phase * speed),
        );
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_CardWavesPainter old) => old.t != t;
}

// ───────────────────────── My Unit timeline ─────────────────────────

class _Timeline extends StatelessWidget {
  const _Timeline({required this.stages});
  final List<UnitStage> stages;

  @override
  Widget build(BuildContext context) {
    final nextIndex = stages.indexWhere((s) => !s.done);
    return Column(
      children: [
        for (var i = 0; i < stages.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 26,
                  child: Column(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: stages[i].done
                              ? hapWarmGrey
                              : Colors.transparent,
                          border: Border.all(
                            color: stages[i].done || i == nextIndex
                                ? hapWarmGrey
                                : Colors.white.withValues(alpha: .3),
                            width: 2,
                          ),
                        ),
                        child: stages[i].done
                            ? const Icon(Icons.check, size: 13, color: hapNavy)
                            : null,
                      ),
                      if (i < stages.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: stages[i].done
                                ? hapWarmGrey
                                : Colors.white.withValues(alpha: .15),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stages[i].title,
                          style: TextStyle(
                            fontFamily: hapFont,
                            fontSize: 14,
                            fontWeight: i == nextIndex
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: stages[i].done || i == nextIndex
                                ? Colors.white
                                : Colors.white.withValues(alpha: .55),
                          ),
                        ),
                        if (stages[i].date != null)
                          Text(
                            stages[i].date!,
                            style: TextStyle(
                              fontFamily: hapFont,
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: .55),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ───────────────────────── Quick actions ─────────────────────────

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        icon: Icons.calendar_month_outlined,
        label: 'Plan\nmy stay',
        danger: false,
        onTap: () => Navigator.pushNamed(context, stayFeature.route),
      ),
      (
        icon: Icons.report_gmailerrorred_outlined,
        label: 'Report\nan issue',
        danger: false,
        onTap: () => Navigator.pushNamed(context, feedbackFeature.route),
      ),
      (
        icon: Icons.airport_shuttle_outlined,
        label: 'Need\na ride',
        danger: false,
        onTap: () => showRideRequest(context),
      ),
      (
        icon: Icons.sos_outlined,
        label: 'Emergency',
        danger: true,
        onTap: () => _showEmergency(context),
      ),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final a in actions)
          Expanded(
            child: Semantics(
              button: true,
              label: a.label.replaceAll('\n', ' '),
              excludeSemantics: true,
              child: InkWell(
                onTap: a.onTap,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: hapNavy.withValues(alpha: .07),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Icon(
                          a.icon,
                          color: a.danger ? const Color(0xFFC43A1F) : hapNavy,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        a.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: hapFont,
                          fontSize: 12.5,
                          height: 1.25,
                          fontWeight: FontWeight.w600,
                          color: hapNavy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ───────────────────────── Emergency ─────────────────────────

/// Egypt's national emergency numbers (UK FCDO / Egyptian government).
const _emergencyNumbers = [
  (icon: Icons.medical_services_outlined, label: 'Ambulance', number: '123'),
  (icon: Icons.local_police_outlined, label: 'Police', number: '122'),
  (icon: Icons.local_fire_department_outlined, label: 'Fire', number: '180'),
  (icon: Icons.shield_outlined, label: 'Tourist police', number: '126'),
];

/// Opens the phone dialer with [number]; nothing is dialled automatically.
Future<void> _dial(BuildContext context, String number) async {
  final ok = await launchUrl(Uri(scheme: 'tel', path: number));
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Call $number from your phone')));
  }
}

void _showEmergency(BuildContext context) {
  const red = Color(0xFFC43A1F);
  Widget tile(
    BuildContext sheet,
    IconData icon,
    String label,
    String number, {
    bool primary = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: primary ? red : hapWarmTint,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _dial(sheet, number),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: primary ? Colors.white : red, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: hapFont,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: primary ? Colors.white : hapNavy,
                    ),
                  ),
                ),
                Text(
                  number,
                  style: TextStyle(
                    fontFamily: hapNumberFont,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: primary ? Colors.white : hapNavy,
                  ),
                ),
                const SizedBox(width: 10),
                Icon(Icons.call, size: 18, color: primary ? Colors.white : red),
              ],
            ),
          ),
        ),
      ),
    );
  }

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.sos_outlined, color: red),
                SizedBox(width: 10),
                Text(
                  'Emergency',
                  style: TextStyle(
                    fontFamily: hapHeadlineFont,
                    fontSize: 22,
                    color: hapNavy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Tap a number to open your phone dialer.',
              style: TextStyle(
                fontFamily: hapFont,
                fontSize: 13,
                color: hapInk,
              ),
            ),
            const SizedBox(height: 16),
            tile(
              sheet,
              _emergencyNumbers.first.icon,
              _emergencyNumbers.first.label,
              _emergencyNumbers.first.number,
              primary: true,
            ),
            for (final e in _emergencyNumbers.skip(1))
              tile(sheet, e.icon, e.label, e.number),
            tile(
              sheet,
              Icons.support_agent,
              'Resort hotline',
              SupportContact.hotline.value,
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () {
                Navigator.pop(sheet);
                _showContacts(context);
              },
              child: const Text(
                'Not urgent? Contact Customer Care',
                style: TextStyle(
                  fontFamily: hapFont,
                  fontWeight: FontWeight.w600,
                  color: hapNavy,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ───────────────────────── Need a ride ─────────────────────────

/// Resort buggy pickup points (prototype list; replace with real stops).
const _ridePlaces = [
  'My unit · Villa B-214',
  'Clubhouse',
  'Beach',
  'Main gate',
  'Commercial strip',
  'Swimmable lagoon',
];

void showRideRequest(BuildContext context) {
  var from = _ridePlaces.first;
  var to = _ridePlaces[2];
  var riders = 2;
  var when = 'Now';
  const times = ['Now', 'In 15 min', 'In 30 min'];

  Widget label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 14),
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: hapFont,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: hapInk,
      ),
    ),
  );

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setSheet) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            0,
            24,
            24 + MediaQuery.viewInsetsOf(sheet).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.airport_shuttle_outlined, color: hapNavy),
                  SizedBox(width: 10),
                  Text(
                    'Need a ride',
                    style: TextStyle(
                      fontFamily: hapHeadlineFont,
                      fontSize: 22,
                      color: hapNavy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'A resort buggy will pick you up inside Swan Lake.',
                style: TextStyle(
                  fontFamily: hapFont,
                  fontSize: 13,
                  color: hapInk,
                ),
              ),
              label('Pickup'),
              DropdownButtonFormField<String>(
                initialValue: from,
                items: [
                  for (final p in _ridePlaces)
                    DropdownMenuItem(value: p, child: Text(p)),
                ],
                onChanged: (v) => setSheet(() => from = v ?? from),
              ),
              label('Destination'),
              DropdownButtonFormField<String>(
                initialValue: to,
                items: [
                  for (final p in _ridePlaces)
                    DropdownMenuItem(value: p, child: Text(p)),
                ],
                onChanged: (v) => setSheet(() => to = v ?? to),
              ),
              if (from == to)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Pickup and destination are the same.',
                    style: TextStyle(
                      fontFamily: hapFont,
                      fontSize: 12.5,
                      color: Color(0xFFC43A1F),
                    ),
                  ),
                ),
              label('Passengers'),
              Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Fewer passengers',
                    onPressed: riders > 1
                        ? () => setSheet(() => riders--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      '$riders',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: hapNumberFont,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: hapNavy,
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'More passengers',
                    onPressed: riders < 6
                        ? () => setSheet(() => riders++)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              label('When'),
              Wrap(
                spacing: 8,
                children: [
                  for (final t in times)
                    ChoiceChip(
                      label: Text(t),
                      selected: when == t,
                      onSelected: (_) => setSheet(() => when = t),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: hapNavy,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: from == to
                    ? null
                    : () {
                        Navigator.pop(sheet);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Ride requested: $from → $to, '
                              '$riders ${riders == 1 ? 'passenger' : 'passengers'}, '
                              '${when.toLowerCase()}. The driver will call you.',
                            ),
                          ),
                        );
                      },
                child: const Text(
                  'Request ride',
                  style: TextStyle(
                    fontFamily: hapFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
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

void _showContacts(BuildContext context) {
  IconData icon(SupportContact c) => switch (c) {
    SupportContact.hotline => Icons.call_outlined,
    SupportContact.email => Icons.mail_outline,
    SupportContact.whatsApp => Icons.chat_outlined,
  };
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Customer Care',
              style: TextStyle(
                fontFamily: hapHeadlineFont,
                fontSize: 22,
                color: hapNavy,
              ),
            ),
            const SizedBox(height: 16),
            for (final c in SupportContact.values)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: hapWarmTint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(icon(c), color: hapNavy, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      c.label,
                      style: const TextStyle(
                        fontFamily: hapFont,
                        fontSize: 13,
                        color: hapInk,
                      ),
                    ),
                    const Spacer(),
                    SelectableText(
                      c.value,
                      style: const TextStyle(
                        fontFamily: hapNumberFont,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: hapNavy,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

// ───────────────────────── Payment reminder ─────────────────────────

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.installment});
  final Installment installment;

  @override
  Widget build(BuildContext context) {
    final i = installment;
    final urgent = i.daysLeft <= 7;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: _SectionTitle('Next installment')),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: (urgent ? hapMelon : hapWarmGrey).withValues(
                    alpha: .14,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'In ${i.daysLeft} days',
                  style: TextStyle(
                    fontFamily: hapNumberFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: urgent ? hapMelon : const Color(0xFF8A6A50),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            i.amount,
            style: const TextStyle(
              fontFamily: hapNumberFont,
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: hapNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Installment ${i.number} of ${i.total}  ·  Due ${i.dueDate}',
            style: const TextStyle(
              fontFamily: hapFont,
              fontSize: 13,
              color: hapInk,
            ),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: i.paidPercent,
              minHeight: 8,
              color: hapNavy,
              backgroundColor: hapWarmTint,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(i.paidPercent * 100).round()}% of unit price paid',
            style: const TextStyle(
              fontFamily: hapNumberFont,
              fontSize: 12,
              color: hapInk,
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () => _showContacts(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: hapNavy,
                side: const BorderSide(color: hapLine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontFamily: hapFont,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: const Icon(Icons.support_agent_outlined, size: 18),
              label: const Text('Payment questions'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bell with unread count on the sea header; opens the notification inbox.
class _NotificationBell extends StatelessWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context) {
    final center = NotificationCenter.instance;
    return ListenableBuilder(
      listenable: center,
      builder: (context, _) {
        final count = center.unreadCount;
        return Semantics(
          button: true,
          label: count > 0 ? 'Notifications, $count unread' : 'Notifications',
          excludeSemantics: true,
          child: Material(
            color: Colors.white.withValues(alpha: .14),
            shape: CircleBorder(
              side: BorderSide(color: Colors.white.withValues(alpha: .25)),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              ),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    if (count > 0)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 17),
                          height: 17,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: hapMelon,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$count',
                            style: const TextStyle(
                              fontFamily: hapNumberFont,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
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
      },
    );
  }
}
