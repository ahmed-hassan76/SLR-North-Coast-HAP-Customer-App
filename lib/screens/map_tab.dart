import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/map_places.dart';
import '../services/weather_service.dart';
import '../theme/portal_theme.dart';
import 'home_tab.dart' show showRideRequest;

/// Set to a place id to open the Map tab focused on that place
/// (used by "View on map" on events).
final mapFocusRequest = ValueNotifier<String?>(null);

const _mapAsset = 'assets/images/compound_map.jpg';
const _favoritesKey = 'map_favorites';
const _recentKey = 'map_recent';
const _starColor = Color(0xFF8C6A4F); // brand Warm Grey, deep
const _defaultFavorites = [myUnitPlaceId, 'clubhouse', 'beach', 'main_gate'];

/// Map tab: an illustrated, zoomable map of Swan Lake with pins, a search
/// and favorites panel, distances from the resident's unit and directions
/// along the compound roads.
class MapTab extends StatefulWidget {
  const MapTab({super.key});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> with TickerProviderStateMixin {
  final _tc = TransformationController();
  late final AnimationController _fly = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  Animation<Matrix4>? _flyAnim;
  final _sheet = DraggableScrollableController();
  final _search = TextEditingController();

  Size _viewport = Size.zero;
  Size _content = Size.zero;
  bool _placed = false;

  PlaceKind? _filter;
  MapPlace? _selected;
  MapRoute? _route;
  List<String> _favorites = List.of(_defaultFavorites);
  List<String> _recent = [];
  int _tab = 0; // 0 = favorites, 1 = recent

  // Turn-by-turn navigation (simulated walk until GPS is calibrated).
  static const _demoMetersPerSecond = 12.0;
  late final Ticker _navTicker = createTicker(_onNavTick);
  bool _navigating = false;
  bool _arrived = false;
  List<Offset> _navPts = const [];
  List<String> _navNodes = const [];
  List<double> _navCum = const [0];
  double _navDist = 0;
  double _heading = 0;
  Duration? _lastTick;
  // While navigating the map is drawn with its own matrix (rotated,
  // heading-up) instead of through the zoom/pan viewer.
  Matrix4? _navM;
  bool _navLogged = false;

  @override
  void initState() {
    super.initState();
    _fly.addListener(() {
      if (_flyAnim != null) _tc.value = _flyAnim!.value;
    });
    mapFocusRequest.addListener(_onFocusRequest);
    _search.addListener(() => setState(() {}));
    _loadFavorites();
  }

  @override
  void dispose() {
    mapFocusRequest.removeListener(_onFocusRequest);
    _navTicker.dispose();
    _fly.dispose();
    _tc.dispose();
    _sheet.dispose();
    _search.dispose();
    super.dispose();
  }

  // ── favorites ──

  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_favoritesKey);
      final recent = prefs.getStringList(_recentKey);
      if (mounted) {
        setState(() {
          if (saved != null) _favorites = saved;
          if (recent != null) _recent = recent;
        });
      }
    } catch (_) {
      // Keep the defaults if storage isn't available.
    }
  }

  Future<void> _toggleFavorite(MapPlace p) async {
    setState(() {
      _favorites.contains(p.id)
          ? _favorites.remove(p.id)
          : _favorites.add(p.id);
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favoritesKey, _favorites);
    } catch (_) {}
  }

  void _onFocusRequest() {
    final id = mapFocusRequest.value;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final place = placeById(id);
      if (place != null && mounted) _select(place, fly: true);
      mapFocusRequest.value = null;
    });
  }

  // ── geometry ──

  Offset _toContent(Offset ref) => Offset(
    ref.dx / mapReferenceSize.width * _content.width,
    ref.dy / mapReferenceSize.height * _content.height,
  );

  /// The matrix the map is currently drawn with.
  Matrix4 get _view => _navigating && _navM != null ? _navM! : _tc.value;

  Offset _toScreen(Offset ref) =>
      MatrixUtils.transformPoint(_view, _toContent(ref));

  double get _scale => _view.getMaxScaleOnAxis();

  static bool _finite(Matrix4 m) => m.storage.every((v) => v.isFinite);

  double get _minScale {
    if (_content.width <= 0 || _content.height <= 0) return 1.0;
    return math.min(
      1.0,
      math.min(
        _viewport.width / _content.width,
        _viewport.height / _content.height,
      ),
    );
  }

  Matrix4 _matrix(double scale, Offset t) => Matrix4.identity()
    ..setEntry(0, 0, scale)
    ..setEntry(1, 1, scale)
    ..setEntry(0, 3, t.dx)
    ..setEntry(1, 3, t.dy);

  /// Opening view: the compound filling the width, sea at the top.
  Matrix4 _overview() {
    if (_content.width <= 0) return Matrix4.identity();
    final s = math.max(_minScale, _viewport.width / _content.width);
    return _matrix(s, Offset((_viewport.width - _content.width * s) / 2, 0));
  }

  Matrix4 _focusOn(Offset ref, {double scale = 2.4}) {
    final p = _toContent(ref);
    final target = Offset(_viewport.width / 2, _viewport.height * .36);
    return _matrix(scale, target - p * scale);
  }

  void _flyTo(Matrix4 to) {
    _flyAnim = Matrix4Tween(
      begin: _tc.value,
      end: to,
    ).animate(CurvedAnimation(parent: _fly, curve: Curves.easeInOutCubic));
    _fly.forward(from: 0);
  }

  // ── actions ──

  void _select(MapPlace place, {bool fly = false}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = place;
      _route = null;
      _recent
        ..remove(place.id)
        ..insert(0, place.id);
      if (_recent.length > 8) _recent = _recent.sublist(0, 8);
    });
    SharedPreferences.getInstance()
        .then((p) => p.setStringList(_recentKey, _recent))
        .catchError((Object _) => true);
    if (fly) _flyTo(_focusOn(place.at));
  }

  void _clearSelection() => setState(() {
    _selected = null;
    _route = null;
  });

  void _directions() {
    final from = placeById(myUnitPlaceId)!;
    final to = _selected;
    if (to == null || to.id == myUnitPlaceId) return;
    final route = routeBetween(from, to);
    setState(() => _route = route);
    final pts = route.points.map(_toContent).toList();
    var r = Rect.fromPoints(pts.first, pts.first);
    for (final p in pts) {
      r = r.expandToInclude(Rect.fromCenter(center: p, width: 1, height: 1));
    }
    r = r.inflate(40);
    final usable = Size(_viewport.width, _viewport.height * .58);
    final s = math.min(
      4.0,
      math.max(
        _minScale,
        math.min(usable.width / r.width, usable.height / r.height),
      ),
    );
    final target = Offset(_viewport.width / 2, _viewport.height * .33);
    _flyTo(_matrix(s, target - r.center * s));
  }

  // ── navigation ──

  void _startNav() {
    final to = _selected;
    if (to == null || to.id == myUnitPlaceId) return;
    final route = _route ?? routeBetween(placeById(myUnitPlaceId)!, to);
    if (route.points.length < 2) {
      debugPrint(
        'MapTab: no route to ${to.id} (${route.points.length} points)',
      );
      return;
    }
    final cum = <double>[0];
    for (var i = 1; i < route.points.length; i++) {
      cum.add(
        cum.last +
            (route.points[i] - route.points[i - 1]).distance *
                metersPerMapPixel,
      );
    }
    _fly.stop();
    setState(() {
      _route = route;
      _navPts = route.points;
      _navNodes = route.nodes;
      _navCum = cum;
      _navDist = 0;
      _arrived = false;
      _navigating = true;
      _heading = _rotationFor(0);
      _navM = _safeNavMatrix(route.points.first, _heading);
    });
    debugPrint(
      'MapTab: start nav to ${to.id}: ${route.points.length} points, '
      '${cum.last.round()} m, viewport $_viewport, content $_content',
    );
    _lastTick = null;
    _navTicker.start();
  }

  void _stopNav() {
    _navTicker.stop();
    setState(() {
      _navigating = false;
      _arrived = false;
      _navM = null;
    });
    if (_selected != null) _flyTo(_focusOn(_selected!.at));
  }

  void _onNavTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 0.0
        : (elapsed - _lastTick!).inMicroseconds / 1e6;
    _lastTick = elapsed;
    final total = _navCum.last;
    _navDist = math.min(total, _navDist + dt * _demoMetersPerSecond);
    final (pos, seg) = _positionAt(_navDist);
    // Turn the map smoothly so the walking direction points up.
    final target = _rotationFor(seg);
    var diff = target - _heading;
    while (diff > math.pi) {
      diff -= 2 * math.pi;
    }
    while (diff < -math.pi) {
      diff += 2 * math.pi;
    }
    _heading += diff * math.min(1.0, dt * 3);
    _navM = _safeNavMatrix(pos, _heading);
    if (_navDist >= total) {
      _arrived = true;
      _navTicker.stop();
    }
    setState(() {});
  }

  /// Position (masterplan coords) after [d] metres, and the segment index.
  (Offset, int) _positionAt(double d) {
    for (var i = 0; i < _navPts.length - 1; i++) {
      if (d <= _navCum[i + 1] || i == _navPts.length - 2) {
        final len = _navCum[i + 1] - _navCum[i];
        final t = len == 0 ? 1.0 : ((d - _navCum[i]) / len).clamp(0.0, 1.0);
        return (Offset.lerp(_navPts[i], _navPts[i + 1], t)!, i);
      }
    }
    return (_navPts.last, math.max(0, _navPts.length - 2));
  }

  /// Map rotation that makes segment [i] point up on screen.
  double _rotationFor(int i) {
    if (_navPts.length < 2) return 0;
    i = i.clamp(0, _navPts.length - 2);
    final v = _toContent(_navPts[i + 1]) - _toContent(_navPts[i]);
    return -math.pi / 2 - math.atan2(v.dy, v.dx);
  }

  /// Navigation matrix, falling back to a plain (north-up) view if the
  /// rotated one comes out invalid.
  Matrix4 _safeNavMatrix(Offset ref, double rotation) {
    final m = _navMatrix(ref, rotation.isFinite ? rotation : 0);
    if (_finite(m)) return m;
    if (!_navLogged) {
      _navLogged = true;
      debugPrint(
        'MapTab: invalid nav matrix at $ref, rotation $rotation, '
        'viewport $_viewport, content $_content',
      );
    }
    final fallback = _focusOn(ref, scale: 3.2);
    return _finite(fallback) ? fallback : _overview();
  }

  Matrix4 _navMatrix(Offset ref, double rotation) {
    const s = 3.2;
    final p = _toContent(ref);
    final target = Offset(_viewport.width / 2, _viewport.height * .64);
    return Matrix4.translationValues(target.dx, target.dy, 0)
        .multiplied(Matrix4.rotationZ(rotation))
        .multiplied(Matrix4.diagonal3Values(s, s, 1))
        .multiplied(Matrix4.translationValues(-p.dx, -p.dy, 0));
  }

  /// Turns along the route: (vertex index, icon, text).
  List<(int, IconData, String)> _maneuvers() {
    final out = <(int, IconData, String)>[];
    for (var i = 1; i < _navPts.length - 1; i++) {
      final a = _navPts[i] - _navPts[i - 1];
      final b = _navPts[i + 1] - _navPts[i];
      var turn = math.atan2(b.dy, b.dx) - math.atan2(a.dy, a.dx);
      while (turn > math.pi) {
        turn -= 2 * math.pi;
      }
      while (turn < -math.pi) {
        turn += 2 * math.pi;
      }
      final deg = turn * 180 / math.pi;
      if (deg.abs() < 25) continue;
      final right = deg > 0; // screen y points down, so clockwise = right
      final node = i - 1 < _navNodes.length ? _navNodes[i - 1] : '';
      final where = junctionNames[node] ?? '';
      final IconData icon;
      if (roundaboutNodes.contains(node)) {
        icon = right ? Icons.roundabout_right : Icons.roundabout_left;
      } else if (deg.abs() > 115) {
        icon = right ? Icons.turn_sharp_right : Icons.turn_sharp_left;
      } else if (deg.abs() < 50) {
        icon = right ? Icons.turn_slight_right : Icons.turn_slight_left;
      } else {
        icon = right ? Icons.turn_right : Icons.turn_left;
      }
      final verb = roundaboutNodes.contains(node)
          ? (right ? 'Take the roundabout right' : 'Take the roundabout left')
          : (right ? 'Turn right' : 'Turn left');
      out.add((i, icon, where.isEmpty ? verb : '$verb $where'));
    }
    out.add((
      _navPts.length - 1,
      Icons.flag,
      'Arrive at ${_selected?.name ?? 'destination'}',
    ));
    return out;
  }

  // ── share ──

  /// Google Maps link for walking directions to [p].
  Uri _mapsLink(MapPlace p) {
    final g = mapToGeo(p.at);
    final dest = '${g.lat.toStringAsFixed(6)},${g.lng.toStringAsFixed(6)}';
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': dest,
      'travelmode': 'walking',
    });
  }

  /// Start: hand off to Google Maps turn-by-turn navigation.
  Future<void> _openInGoogleMaps(MapPlace p) async {
    final g = mapToGeo(p.at);
    final nav = Uri.parse(
      'google.navigation:q=${g.lat.toStringAsFixed(6)},${g.lng.toStringAsFixed(6)}&mode=w',
    );
    var ok = false;
    try {
      ok = await launchUrl(nav, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok) {
      try {
        ok = await launchUrl(
          _mapsLink(p),
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {}
    }
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't open Google Maps")),
      );
    }
  }

  void _share(MapPlace p) {
    final r = _fromUnit(p);
    final text = StringBuffer('${p.name} · Swan Lake North Coast');
    if (r != null) {
      text.write(
        '\n${r.distanceLabel} from Villa B-214 · ${r.walkMinutes} min walk',
      );
    }
    text.write('\n${p.description}');
    text.write('\n${_mapsLink(p)}');
    SharePlus.instance.share(
      ShareParams(text: text.toString(), subject: p.name),
    );
  }

  MapRoute? _fromUnit(MapPlace p) =>
      p.id == myUnitPlaceId ? null : routeBetween(placeById(myUnitPlaceId)!, p);

  bool _visible(MapPlace p) {
    if (p.id == _selected?.id) return true;
    if (p.kind == PlaceKind.mine) return true;
    if (p.hidden) return false;
    return _filter == null || p.kind == _filter;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final myUnit = placeById(myUnitPlaceId)!;
    return Scaffold(
      backgroundColor: const Color(0xFFD8C29E),
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, box) {
          // The tab can be built before the screen size is known (width 0);
          // wait for a real size so the map isn't placed with invalid values.
          if (!box.hasBoundedWidth ||
              !box.hasBoundedHeight ||
              box.maxWidth <= 0 ||
              box.maxHeight <= 0) {
            return const SizedBox.expand();
          }
          final sizeChanged = _viewport != box.biggest;
          _viewport = box.biggest;
          final w = box.maxWidth;
          _content = Size(
            w,
            w * mapReferenceSize.height / mapReferenceSize.width,
          );
          final broken = !_tc.value.storage.every((v) => v.isFinite);
          if (!_placed) {
            _placed = true;
            _tc.value = _overview();
          } else if (broken ||
              (sizeChanged && !_navigating && _selected == null)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _tc.value = _overview();
            });
          }
          return Stack(
            children: [
              // While navigating: the map turned heading-up under you.
              if (_navigating)
                Positioned(
                  left: 0,
                  top: 0,
                  width: _content.width,
                  height: _content.height,
                  child: IgnorePointer(
                    child: Transform(
                      transform: _view,
                      child: Image.asset(
                        _mapAsset,
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                )
              else
                // The illustrated map: pinch to zoom, drag to move.
                Positioned.fill(
                  child: InteractiveViewer(
                    transformationController: _tc,
                    constrained: false,
                    minScale: _minScale,
                    maxScale: 5,
                    panEnabled: !_navigating,
                    scaleEnabled: !_navigating,
                    boundaryMargin: EdgeInsets.all(w * 1.2),
                    onInteractionStart: (_) => _fly.stop(),
                    child: SizedBox(
                      width: _content.width,
                      height: _content.height,
                      child: Image.asset(
                        _mapAsset,
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                ),
              // Route and pins, kept the same size at any zoom.
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _tc,
                  builder: (context, _) => Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (_route != null)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _RoutePainter(
                                [for (final p in _route!.points) _toScreen(p)],
                                navigating: _navigating,
                                done: _navigating
                                    ? _positionAt(_navDist)
                                    : null,
                                doneScreen: _navigating
                                    ? _toScreen(_positionAt(_navDist).$1)
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      for (final p in mapPlaces)
                        if (_visible(p)) _pin(p),
                    ],
                  ),
                ),
              ),
              // Title and map buttons at the top.
              if (_navigating) ..._navOverlay(top),
              if (!_navigating)
                Positioned(
                  left: 12,
                  right: 12,
                  top: top + 10,
                  child: _Header(
                    filter: _filter,
                    onFilter: (k) => setState(() => _filter = k),
                  ),
                ),
              if (!_navigating)
                Positioned(
                  right: 12,
                  top: top + 112,
                  child: Column(
                    children: [
                      _RoundButton(
                        icon: Icons.zoom_out_map,
                        tooltip: 'Show whole map',
                        onTap: () => _flyTo(_overview()),
                      ),
                      const SizedBox(height: 10),
                      _RoundButton(
                        icon: Icons.home_outlined,
                        tooltip: 'My unit',
                        onTap: () => _select(myUnit, fly: true),
                      ),
                    ],
                  ),
                ),
              // Bottom: search & favorites, or the selected place.
              if (_navigating)
                const SizedBox.shrink()
              else if (_selected == null)
                Positioned.fill(child: _searchPanel())
              else
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: _PlaceCard(
                    key: ValueKey(_selected!.id),
                    place: _selected!,
                    fromUnit: _route ?? _fromUnit(_selected!),
                    routeShown: _route != null,
                    favorite: _favorites.contains(_selected!.id),
                    onFavorite: () => _toggleFavorite(_selected!),
                    onClose: _clearSelection,
                    onDirections: _directions,
                    onStart: () => _openInGoogleMaps(_selected!),
                    onShare: () => _share(_selected!),
                    onRide: () => showRideRequest(context),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ── search & favorites panel ──

  Widget _searchPanel() {
    final q = _search.text.trim().toLowerCase();
    // Places are listed only when searching.
    final searching = q.isNotEmpty;
    final results = [
      for (final p in mapPlaces)
        if (!p.hidden && (_filter == null || p.kind == _filter))
          if (q.isEmpty || p.name.toLowerCase().contains(q)) p,
    ];
    final tabPlaces = [
      for (final id in (_tab == 0 ? _favorites : _recent)) ?placeById(id),
    ];

    return DraggableScrollableSheet(
      controller: _sheet,
      initialChildSize: .30,
      minChildSize: .14,
      maxChildSize: .88,
      snap: true,
      snapSizes: const [.30],
      builder: (context, scroll) => DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          boxShadow: [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 24,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: hapLine,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Search.
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onTap: () {
                if (_sheet.isAttached && _sheet.size < .6) {
                  _sheet.animateTo(
                    .88,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                  );
                }
              },
              style: const TextStyle(
                fontFamily: hapFont,
                fontSize: 15,
                color: hapNavy,
              ),
              decoration: InputDecoration(
                hintText: 'Search Swan Lake',
                hintStyle: const TextStyle(fontFamily: hapFont, color: hapInk),
                prefixIcon: const Icon(Icons.search, color: hapNavy),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close, color: hapInk),
                        onPressed: _search.clear,
                      ),
                filled: true,
                fillColor: hapWarmTint,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: hapNavy, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (searching) ...[
              const _PanelTitle('Results'),
              const SizedBox(height: 4),
              if (results.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'No places match your search.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: hapFont,
                      fontSize: 14,
                      color: hapInk,
                    ),
                  ),
                )
              else
                for (final p in results) _row(p),
            ] else ...[
              // Favorites | Recent tabs.
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: hapWarmTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    for (final (i, label, icon) in const [
                      (0, 'Favorites', Icons.star_rounded),
                      (1, 'Recent', Icons.history),
                    ])
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: _tab == i,
                          child: GestureDetector(
                            onTap: () => setState(() => _tab = i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: _tab == i
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(11),
                                boxShadow: _tab == i
                                    ? const [
                                        BoxShadow(
                                          color: Color(0x14000000),
                                          blurRadius: 6,
                                          offset: Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    icon,
                                    size: 17,
                                    color: _tab == i ? _starColor : hapInk,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    label,
                                    style: TextStyle(
                                      fontFamily: hapFont,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _tab == i ? hapNavy : hapInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              if (tabPlaces.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  child: Text(
                    _tab == 0
                        ? 'Tap ☆ on any place to save it here.'
                        : 'Places you open will show up here.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: hapFont,
                      fontSize: 13.5,
                      color: hapInk,
                    ),
                  ),
                )
              else
                for (final p in tabPlaces) _row(p),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _navOverlay(double top) {
    final steps = _maneuvers();
    final upcoming = [
      for (final m in steps)
        if (_navCum[m.$1] > _navDist + 1) m,
    ];
    final next = upcoming.isEmpty ? steps.last : upcoming.first;
    final then = upcoming.length > 1 ? upcoming[1] : null;
    final toNext = math.max(0.0, _navCum[next.$1] - _navDist);
    final remaining = math.max(0.0, _navCum.last - _navDist);
    final mins = math.max(1, (remaining / walkMetersPerMinute).ceil());
    final eta = WeatherService.instance.current.resortNow.add(
      Duration(minutes: mins),
    );
    final h = eta.hour % 12 == 0 ? 12 : eta.hour % 12;
    final etaLabel =
        '$h:${eta.minute.toString().padLeft(2, '0')} ${eta.hour < 12 ? 'AM' : 'PM'}';
    String dist(double m) => m < 1000
        ? '${math.max(10, (m / 10).round() * 10)} m'
        : '${(m / 1000).toStringAsFixed(1)} km';

    return [
      // You: the arrow stays put while the map moves under it.
      Positioned(
        left: _viewport.width / 2 - 26,
        top: _viewport.height * .64 - 26,
        child: const IgnorePointer(child: _YouArrow()),
      ),
      // Instruction banner.
      Positioned(
        left: 12,
        right: 12,
        top: top + 10,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F5C57),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x44000000),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    _arrived ? Icons.flag : next.$2,
                    color: Colors.white,
                    size: 40,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _arrived ? 'You have arrived' : dist(toNext),
                          style: const TextStyle(
                            fontFamily: hapNumberFont,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _arrived ? (_selected?.name ?? '') : next.$3,
                          style: const TextStyle(
                            fontFamily: hapFont,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (then != null && !_arrived)
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B4744),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Then',
                      style: TextStyle(
                        fontFamily: hapFont,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(then.$2, color: Colors.white, size: 20),
                  ],
                ),
              ),
          ],
        ),
      ),
      // Trip summary and exit.
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 18),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 20,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _arrived ? 'Arrived' : '$mins min',
                      style: const TextStyle(
                        fontFamily: hapNumberFont,
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF188038),
                      ),
                    ),
                    Text(
                      _arrived
                          ? (_selected?.name ?? '')
                          : '${dist(remaining)} · $etaLabel · walking',
                      style: const TextStyle(
                        fontFamily: hapFont,
                        fontSize: 13.5,
                        color: hapInk,
                      ),
                    ),
                    const Text(
                      'Simulated walk · live GPS coming soon',
                      style: TextStyle(
                        fontFamily: hapFont,
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: hapInk,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: _stopNav,
                style: FilledButton.styleFrom(
                  backgroundColor: _arrived ? hapNavy : const Color(0xFFD93025),
                  minimumSize: const Size(96, 52),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  _arrived ? 'Done' : 'Exit',
                  style: const TextStyle(
                    fontFamily: hapFont,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _row(MapPlace p) => _PlaceRow(
    place: p,
    route: _fromUnit(p),
    favorite: _favorites.contains(p.id),
    onTap: () => _select(p, fly: true),
    onFavorite: () => _toggleFavorite(p),
  );

  // ── pins ──

  Widget _pin(MapPlace p) {
    final at = _toScreen(p.at);
    final selected = p.id == _selected?.id;
    final showLabel = selected || p.kind == PlaceKind.mine || _scale >= 1.7;
    final size = selected ? 38.0 : 30.0;
    return Positioned(
      left: at.dx - 70,
      top: at.dy - size / 2,
      width: 140,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => _select(p, fly: _scale < 1.6),
        child: Semantics(
          button: true,
          selected: selected,
          label: p.name,
          excludeSemantics: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: p.kind.color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: selected ? 3 : 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x55000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  p.icon ?? p.kind.icon,
                  size: selected ? 19 : 15,
                  color: Colors.white,
                ),
              ),
              if (showLabel) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .94),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    p.kind == PlaceKind.mine ? 'My unit' : p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: hapFont,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: hapNavy,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Pieces ─────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.filter, required this.onFilter});
  final PlaceKind? filter;
  final ValueChanged<PlaceKind?> onFilter;

  @override
  Widget build(BuildContext context) {
    final kinds = <PlaceKind?>[
      null,
      PlaceKind.home,
      PlaceKind.leisure,
      PlaceKind.services,
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .96),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: const Text(
              'Swan Lake map',
              style: TextStyle(
                fontFamily: hapHeadlineFont,
                fontSize: 18,
                letterSpacing: 1,
                color: hapNavy,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final k in kinds)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      avatar: k == null
                          ? null
                          : Icon(
                              k.icon,
                              size: 16,
                              color: filter == k ? Colors.white : k.color,
                            ),
                      label: Text(k?.label ?? 'All'),
                      selected: filter == k,
                      onSelected: (_) => onFilter(k),
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      labelStyle: TextStyle(
                        fontFamily: hapFont,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: filter == k ? Colors.white : hapNavy,
                      ),
                      selectedColor: hapNavy,
                      backgroundColor: Colors.white,
                      side: BorderSide(color: filter == k ? hapNavy : hapLine),
                      shape: const StadiumBorder(),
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

class _PanelTitle extends StatelessWidget {
  const _PanelTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontFamily: hapFont,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.2,
        color: hapNavy,
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.place,
    required this.route,
    required this.favorite,
    required this.onTap,
    required this.onFavorite,
  });
  final MapPlace place;
  final MapRoute? route;
  final bool favorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: place.kind.color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                place.icon ?? place.kind.icon,
                size: 19,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: const TextStyle(
                      fontFamily: hapFont,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: hapNavy,
                    ),
                  ),
                  Text(
                    route == null
                        ? place.kind.label
                        : '${place.kind.label} · ${route!.distanceLabel} · ${route!.walkMinutes} min walk',
                    style: const TextStyle(
                      fontFamily: hapFont,
                      fontSize: 12,
                      color: hapInk,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: favorite ? 'Remove from favorites' : 'Add to favorites',
              onPressed: onFavorite,
              icon: Icon(
                favorite ? Icons.star_rounded : Icons.star_outline_rounded,
                color: favorite ? _starColor : hapInk,
                size: 26,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 4,
        shadowColor: const Color(0x44000000),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, color: hapNavy),
          ),
        ),
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    super.key,
    required this.place,
    required this.fromUnit,
    required this.routeShown,
    required this.favorite,
    required this.onFavorite,
    required this.onClose,
    required this.onDirections,
    required this.onStart,
    required this.onShare,
    required this.onRide,
  });
  final MapPlace place;
  final MapRoute? fromUnit;
  final bool routeShown;
  final bool favorite;
  final VoidCallback onFavorite;
  final VoidCallback onClose;
  final VoidCallback onDirections;
  final VoidCallback onStart;
  final VoidCallback onShare;
  final VoidCallback onRide;

  @override
  Widget build(BuildContext context) {
    final r = fromUnit;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      elevation: 8,
      shadowColor: const Color(0x33000000),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 6, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: place.kind.color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    place.icon ?? place.kind.icon,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        style: const TextStyle(
                          fontFamily: hapFont,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: hapNavy,
                        ),
                      ),
                      Text(
                        place.kind.label.toUpperCase(),
                        style: TextStyle(
                          fontFamily: hapFont,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.6,
                          color: place.kind.color,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: favorite
                      ? 'Remove from favorites'
                      : 'Add to favorites',
                  onPressed: onFavorite,
                  icon: Icon(
                    favorite ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: favorite ? _starColor : hapInk,
                    size: 26,
                  ),
                ),
                IconButton(
                  tooltip: 'Back to search',
                  onPressed: onClose,
                  icon: const Icon(Icons.close, color: hapInk),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Text(
                place.description,
                style: const TextStyle(
                  fontFamily: hapFont,
                  fontSize: 13,
                  height: 1.4,
                  color: hapInk,
                ),
              ),
            ),
            if (r != null) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _Fact(
                      icon: Icons.straighten,
                      text: '${r.distanceLabel} from your unit',
                    ),
                    _Fact(
                      icon: Icons.directions_walk,
                      text: '${r.walkMinutes} min walk',
                    ),
                    _Fact(
                      icon: Icons.airport_shuttle_outlined,
                      text: '${r.buggyMinutes} min by buggy',
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (r != null) ...[
                    _Pill(
                      icon: routeShown ? Icons.check : Icons.directions,
                      label: routeShown ? 'Route shown' : 'Directions',
                      onTap: onDirections,
                    ),
                    const SizedBox(width: 8),
                    _Pill(
                      icon: Icons.navigation,
                      label: 'Start',
                      onTap: onStart,
                      primary: true,
                    ),
                    const SizedBox(width: 8),
                    _Pill(
                      icon: Icons.airport_shuttle_outlined,
                      label: 'Need a ride',
                      onTap: onRide,
                    ),
                    const SizedBox(width: 8),
                  ],
                  _Pill(
                    icon: Icons.share_outlined,
                    label: 'Share',
                    onTap: onShare,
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

/// Google-style pill button for the place card.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : hapNavy;
    return Material(
      color: primary ? hapNavy : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(color: primary ? hapNavy : hapLine),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontFamily: hapFont,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Your position while navigating: blue disc with a direction arrow.
class _YouArrow extends StatelessWidget {
  const _YouArrow();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1A73E8).withValues(alpha: .18),
            ),
          ),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1A73E8),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.navigation, size: 16, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: hapInk),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            fontFamily: hapFont,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: hapNavy,
          ),
        ),
      ],
    );
  }
}

/// The route along the roads. While navigating it is Google-style blue,
/// with the part already walked faded.
class _RoutePainter extends CustomPainter {
  _RoutePainter(
    this.points, {
    this.navigating = false,
    this.done,
    this.doneScreen,
  });
  final List<Offset> points;
  final bool navigating;

  /// While navigating: (position, segment index) reached so far.
  final (Offset, int)? done;
  final Offset? doneScreen;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 ||
        points.any((p) => !p.dx.isFinite || !p.dy.isFinite) ||
        (doneScreen != null &&
            !(doneScreen!.dx.isFinite && doneScreen!.dy.isFinite))) {
      return;
    }
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    Path line(List<Offset> pts) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      return path;
    }

    if (!navigating || done == null || doneScreen == null) {
      final path = line(points);
      canvas.drawPath(path, stroke(Colors.white, 9));
      canvas.drawPath(path, stroke(hapNavy, 5));
      return;
    }
    final seg = done!.$2;
    final walked = [...points.take(seg + 1), doneScreen!];
    final ahead = [doneScreen!, ...points.skip(seg + 1)];
    final w = line(walked), a = line(ahead);
    canvas.drawPath(w, stroke(const Color(0xFF8AB4F8), 12));
    canvas.drawPath(a, stroke(const Color(0xFF0B4FB3), 16));
    canvas.drawPath(a, stroke(const Color(0xFF1A73E8), 11));
  }

  @override
  bool shouldRepaint(_RoutePainter old) => true;
}
