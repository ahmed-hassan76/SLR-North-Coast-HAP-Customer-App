// Swan Lake North Coast compound map: places and the road network.
//
// Positions are in pixels of the reference masterplan image (668 x 940,
// assets/images/masterplan.jpg). A sharper image with the same framing can
// replace it without changing these numbers.
// Approximate: estimated from the masterplan; confirm with the site team.

import 'dart:collection';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const mapReferenceSize = Size(668, 940);

/// Real-world scale of the masterplan (from the 2,100,000 m² plot area).
const metersPerMapPixel = 2.22;

const walkMetersPerMinute = 80.0;
const buggyMetersPerMinute = 300.0; // ~18 km/h

const myUnitPlaceId = 'my_unit';

/// Real-world position of the compound, for the satellite view.
/// From a property listing (31.0862 N, 28.0600 E); confirm with the site team.
const resortLatitude = 31.0862;
const resortLongitude = 28.0600;

/// The masterplan point placed at [resortLatitude]/[resortLongitude].
/// The masterplan is assumed north-up (beach at the top).
const resortAnchor = Offset(330, 480);

/// Converts a masterplan position to approximate GPS coordinates.
({double lat, double lng}) mapToGeo(Offset ref) {
  final east = (ref.dx - resortAnchor.dx) * metersPerMapPixel;
  final north = (resortAnchor.dy - ref.dy) * metersPerMapPixel;
  return (
    lat: resortLatitude + north / 111320,
    lng:
        resortLongitude +
        east / (111320 * math.cos(resortLatitude * math.pi / 180)),
  );
}

enum PlaceKind {
  home('Homes', Icons.villa_outlined, Color(0xFF7A5C44)),
  leisure('Leisure', Icons.pool, Color(0xFF12407A)),
  services('Services', Icons.storefront_outlined, Color(0xFF3A2E9E)),
  mine('My unit', Icons.home, Color(0xFFB8381D));

  const PlaceKind(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

class MapPlace {
  const MapPlace({
    required this.id,
    required this.name,
    required this.kind,
    required this.at,
    required this.via,
    required this.description,
    this.icon,
    this.hidden = false,
  });

  final String id;
  final String name;
  final PlaceKind kind;

  /// Position on the reference masterplan image.
  final Offset at;

  /// The road node this place is reached from.
  final String via;
  final String description;
  final IconData? icon;

  /// Not shown as a pin unless something points to it (e.g. an event).
  final bool hidden;
}

const mapPlaces = <MapPlace>[
  MapPlace(
    id: myUnitPlaceId,
    name: 'My unit · Villa B-214',
    kind: PlaceKind.mine,
    at: Offset(150, 282),
    via: 'villasW',
    description: 'Your standalone villa.',
  ),
  // Homes
  MapPlace(
    id: 'villas',
    name: 'Villas (VLA / VLB / VLC)',
    kind: PlaceKind.home,
    at: Offset(175, 340),
    via: 'villasW',
    description: 'Standalone villa clusters around the lagoons.',
  ),
  MapPlace(
    id: 'single_storey_villas',
    name: 'Single storey villas',
    kind: PlaceKind.home,
    at: Offset(180, 190),
    via: 'nw',
    description: 'Single-level villas near the beach.',
  ),
  MapPlace(
    id: 'branded_villas',
    name: 'Branded villas',
    kind: PlaceKind.home,
    at: Offset(468, 282),
    via: 'bv',
    description: 'Uphill branded villas with sea views.',
  ),
  MapPlace(
    id: 'cabins',
    name: 'Cabins',
    kind: PlaceKind.home,
    at: Offset(292, 138),
    via: 'r4',
    description: 'Beachfront cabins.',
  ),
  MapPlace(
    id: 'townhouses',
    name: 'Townhouses',
    kind: PlaceKind.home,
    at: Offset(220, 503),
    via: 'w2',
    description: '4-unit and 6-unit townhouse clusters.',
  ),
  MapPlace(
    id: 'chalets_junior',
    name: 'Chalets (Junior 2BR)',
    kind: PlaceKind.home,
    at: Offset(210, 606),
    via: 'w4',
    description: 'Two-bedroom chalets.',
  ),
  MapPlace(
    id: 'chalets_senior',
    name: 'Chalets (Senior 3BR)',
    kind: PlaceKind.home,
    at: Offset(510, 593),
    via: 'e3',
    description: 'Three-bedroom chalets.',
  ),
  MapPlace(
    id: 'chalets_sa',
    name: 'Chalets (SA)',
    kind: PlaceKind.home,
    at: Offset(485, 668),
    via: 'e2',
    description: 'Chalets near the south lagoon.',
  ),
  MapPlace(
    id: 'branded_apartments',
    name: 'Branded apartments',
    kind: PlaceKind.home,
    at: Offset(180, 706),
    via: 'w6',
    description: 'Branded apartment buildings.',
  ),
  // Leisure
  MapPlace(
    id: 'clubhouse',
    name: 'Clubhouse',
    kind: PlaceKind.leisure,
    icon: Icons.local_cafe_outlined,
    at: Offset(380, 392),
    via: 'clubE',
    description: 'Main pool, terrace, restaurant and resident lounge.',
  ),
  MapPlace(
    id: 'island',
    name: 'Island',
    kind: PlaceKind.leisure,
    icon: Icons.landscape_outlined,
    at: Offset(478, 487),
    via: 'bridge',
    description: 'Homes on the lagoon island, reached by bridge.',
  ),
  MapPlace(
    id: 'lagoon',
    name: 'Swimmable lagoon',
    kind: PlaceKind.leisure,
    icon: Icons.pool,
    at: Offset(392, 468),
    via: 'e1',
    description: 'Crystal lagoon around the island.',
  ),
  MapPlace(
    id: 'courts',
    name: 'Sports courts',
    kind: PlaceKind.leisure,
    icon: Icons.sports_tennis,
    at: Offset(352, 612),
    via: 'courtsJ',
    description: 'Padel and tennis courts.',
  ),
  MapPlace(
    id: 'beach',
    name: 'Beach',
    kind: PlaceKind.leisure,
    icon: Icons.beach_access_outlined,
    at: Offset(430, 92),
    via: 'beachN',
    description: 'The Mediterranean shore of Swan Lake.',
  ),
  MapPlace(
    id: 'hotel',
    name: 'Hotel',
    kind: PlaceKind.leisure,
    icon: Icons.hotel_outlined,
    at: Offset(570, 140),
    via: 'hotelGate',
    description: 'Resort hotel with 470 keys.',
  ),
  // Services
  MapPlace(
    id: 'main_gate',
    name: 'Main gate',
    kind: PlaceKind.services,
    icon: Icons.door_sliding_outlined,
    at: Offset(293, 842),
    via: 'gate',
    description: 'Entrance from the International Coastal Road.',
  ),
  MapPlace(
    id: 'commercial',
    name: 'Commercial strip',
    kind: PlaceKind.services,
    icon: Icons.storefront_outlined,
    at: Offset(165, 775),
    via: 'commercialN',
    description: 'Shops, cafés and daily needs.',
  ),
  MapPlace(
    id: 'mixed_use',
    name: 'Mixed use',
    kind: PlaceKind.services,
    icon: Icons.apartment_outlined,
    at: Offset(360, 765),
    via: 'mixedN',
    description: 'Offices, services and dining.',
  ),
  MapPlace(
    id: 'utilities',
    name: 'Utilities',
    kind: PlaceKind.services,
    icon: Icons.bolt_outlined,
    at: Offset(490, 717),
    via: 'e2',
    description: 'Compound utilities building.',
  ),
  // Event venues (shown when an event points to them)
  MapPlace(
    id: 'main_pool',
    name: 'Main pool · Clubhouse',
    kind: PlaceKind.leisure,
    icon: Icons.pool,
    at: Offset(405, 412),
    via: 'clubE',
    hidden: true,
    description: 'Pool deck at the Clubhouse.',
  ),
  MapPlace(
    id: 'clubhouse_terrace',
    name: 'Clubhouse terrace',
    kind: PlaceKind.leisure,
    icon: Icons.deck_outlined,
    at: Offset(395, 380),
    via: 'clubE',
    hidden: true,
    description: 'Terrace at the Clubhouse.',
  ),
  MapPlace(
    id: 'clubhouse_lawn',
    name: 'Clubhouse lawn',
    kind: PlaceKind.leisure,
    icon: Icons.grass,
    at: Offset(350, 420),
    via: 'clubE',
    hidden: true,
    description: 'Lawn beside the Clubhouse.',
  ),
  MapPlace(
    id: 'kids_club',
    name: 'Kids club',
    kind: PlaceKind.leisure,
    icon: Icons.child_care_outlined,
    at: Offset(352, 378),
    via: 'clubE',
    hidden: true,
    description: 'Kids club next to the Clubhouse.',
  ),
  MapPlace(
    id: 'kids_pool',
    name: 'Kids pool',
    kind: PlaceKind.leisure,
    icon: Icons.pool,
    at: Offset(420, 420),
    via: 'clubE',
    hidden: true,
    description: 'Shallow pool for children.',
  ),
  MapPlace(
    id: 'sports_courts',
    name: 'Sports courts',
    kind: PlaceKind.leisure,
    icon: Icons.sports_tennis,
    at: Offset(352, 612),
    via: 'courtsJ',
    hidden: true,
    description: 'Padel and tennis courts.',
  ),
  MapPlace(
    id: 'main_beach',
    name: 'Main beach',
    kind: PlaceKind.leisure,
    icon: Icons.beach_access_outlined,
    at: Offset(430, 92),
    via: 'beachN',
    hidden: true,
    description: 'Main beach.',
  ),
  MapPlace(
    id: 'beach_promenade',
    name: 'Beach promenade',
    kind: PlaceKind.leisure,
    icon: Icons.directions_walk,
    at: Offset(250, 110),
    via: 'beachN',
    hidden: true,
    description: 'Walkway along the shore.',
  ),
  MapPlace(
    id: 'beach_restaurant',
    name: 'Beach restaurant',
    kind: PlaceKind.leisure,
    icon: Icons.restaurant,
    at: Offset(365, 112),
    via: 'beachN',
    hidden: true,
    description: 'Restaurant on the beach.',
  ),
  MapPlace(
    id: 'beach_lawn',
    name: 'Beach lawn cinema',
    kind: PlaceKind.leisure,
    icon: Icons.movie_outlined,
    at: Offset(330, 125),
    via: 'beachN',
    hidden: true,
    description: 'Outdoor screen on the beach lawn.',
  ),
];

MapPlace? placeById(String id) {
  for (final p in mapPlaces) {
    if (p.id == id) return p;
  }
  return null;
}

/// Junctions on the compound roads (approximate).
const _nodes = <String, Offset>{
  'gate': Offset(293, 830),
  'r1': Offset(306, 683),
  'courtsJ': Offset(313, 600),
  'r2': Offset(322, 437),
  'n300': Offset(312, 300),
  'r4': Offset(300, 175),
  'beachN': Offset(300, 118),
  'w2': Offset(210, 441),
  'w1': Offset(105, 446),
  'w4': Offset(210, 602),
  'w5': Offset(96, 600),
  'w6': Offset(180, 686),
  'w3': Offset(86, 688),
  'sw': Offset(74, 836),
  'villasW': Offset(190, 300),
  'nw': Offset(220, 185),
  'clubE': Offset(362, 410),
  'lagW': Offset(336, 480),
  'e1': Offset(382, 528),
  'bridge': Offset(418, 526),
  'e3': Offset(414, 578),
  'e2': Offset(412, 683),
  'bv': Offset(390, 300),
  'ne1': Offset(390, 190),
  'hotelGate': Offset(505, 165),
  'commercialN': Offset(200, 836),
  'mixedN': Offset(362, 836),
};

const _edges = <(String, String)>[
  // Central boulevard.
  ('gate', 'r1'), ('r1', 'courtsJ'), ('courtsJ', 'r2'), ('r2', 'n300'),
  ('n300', 'r4'), ('r4', 'beachN'),
  // West: cross streets and the west road.
  ('r2', 'w2'), ('w2', 'w1'), ('w1', 'w5'), ('w5', 'w3'), ('w3', 'sw'),
  ('courtsJ', 'w4'), ('w4', 'w5'), ('r1', 'w6'), ('w6', 'w3'),
  // South: along the gate.
  ('sw', 'commercialN'), ('commercialN', 'gate'), ('gate', 'mixedN'),
  // East: round the lagoon, the bridge, the chalets.
  ('r2', 'clubE'), ('r2', 'lagW'), ('lagW', 'e1'), ('e1', 'bridge'),
  ('e1', 'e3'), ('e3', 'e2'), ('e2', 'r1'),
  // North: villas, branded villas, hotel.
  ('n300', 'villasW'), ('villasW', 'nw'), ('nw', 'r4'),
  ('n300', 'bv'), ('bv', 'ne1'), ('ne1', 'r4'), ('ne1', 'hotelGate'),
];

/// Road segments for drawing the map; `main` marks the central boulevard.
const _mainRoad = {
  ('gate', 'r1'),
  ('r1', 'courtsJ'),
  ('courtsJ', 'r2'),
  ('r2', 'n300'),
  ('n300', 'r4'),
  ('r4', 'beachN'),
};

List<({Offset a, Offset b, bool main})> get mapRoadSegments => [
  for (final (x, y) in _edges)
    (a: _nodes[x]!, b: _nodes[y]!, main: _mainRoad.contains((x, y))),
];

/// Names for turn-by-turn instructions at the main junctions.
const junctionNames = <String, String>{
  'gate': 'at the main gate',
  'r1': 'at the south roundabout',
  'r2': 'at the central roundabout',
  'r4': 'at the north roundabout',
  'courtsJ': 'by the sports courts',
  'n300': 'onto the villas street',
  'clubE': 'toward the Clubhouse',
  'bridge': 'onto the island bridge',
  'hotelGate': 'at the hotel entrance',
};

const roundaboutNodes = {'r1', 'r2', 'r4'};

/// Roundabouts on the boulevard.
List<Offset> get mapRoundabouts => [
  _nodes['r1']!,
  _nodes['r2']!,
  _nodes['r4']!,
];

/// A route between two places along the compound roads.
class MapRoute {
  const MapRoute(this.points, this.meters, [this.nodes = const []]);
  final List<Offset> points;
  final double meters;

  /// Road junctions passed, in order (points[i] is nodes[i - 1]).
  final List<String> nodes;

  int get walkMinutes => math.max(1, (meters / walkMetersPerMinute).round());
  int get buggyMinutes => math.max(1, (meters / buggyMetersPerMinute).round());
  String get distanceLabel => meters < 1000
      ? '${(meters / 10).round() * 10} m'
      : '${(meters / 1000).toStringAsFixed(1)} km';
}

/// Shortest route along the roads (Dijkstra over the junctions).
MapRoute routeBetween(MapPlace from, MapPlace to) {
  final adj = <String, List<String>>{};
  for (final (a, b) in _edges) {
    adj.putIfAbsent(a, () => []).add(b);
    adj.putIfAbsent(b, () => []).add(a);
  }
  double d(String a, String b) => (_nodes[a]! - _nodes[b]!).distance;

  final dist = <String, double>{from.via: 0};
  final prev = <String, String>{};
  final queue = SplayTreeSet<(double, String)>((x, y) {
    final c = x.$1.compareTo(y.$1);
    return c != 0 ? c : x.$2.compareTo(y.$2);
  })..add((0, from.via));
  while (queue.isNotEmpty) {
    final (cost, node) = queue.first;
    queue.remove(queue.first);
    if (node == to.via) break;
    if (cost > (dist[node] ?? double.infinity)) continue;
    for (final n in adj[node] ?? const <String>[]) {
      final c = cost + d(node, n);
      if (c < (dist[n] ?? double.infinity)) {
        dist[n] = c;
        prev[n] = node;
        queue.add((c, n));
      }
    }
  }

  final nodes = <String>[to.via];
  while (nodes.first != from.via && prev[nodes.first] != null) {
    nodes.insert(0, prev[nodes.first]!);
  }
  final points = <Offset>[from.at, for (final n in nodes) _nodes[n]!, to.at];
  var px = 0.0;
  for (var i = 1; i < points.length; i++) {
    px += (points[i] - points[i - 1]).distance;
  }
  return MapRoute(points, px * metersPerMapPixel, nodes);
}
