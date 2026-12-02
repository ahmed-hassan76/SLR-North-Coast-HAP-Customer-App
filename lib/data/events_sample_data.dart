// SAMPLE DATA for the Entertainment tab (prototype only).
// Replace with the events calendar from the resort's activities team later.

import 'package:material_ui/material_ui.dart';

enum EventCategory {
  wellness('Wellness'),
  kids('Kids'),
  family('Family'),
  sports('Sports'),
  nightlife('Nightlife'),
  dining('Dining');

  const EventCategory(this.label);
  final String label;
}

class ResortEvent {
  const ResortEvent({
    required this.title,
    required this.category,
    required this.icon,
    required this.start,
    required this.duration,
    required this.location,
    required this.description,
    required this.price,
    required this.mapPlaceId,
    this.bookingRequired = false,
    this.audience,
  });

  final String title;
  final EventCategory category;
  final IconData icon;
  final DateTime start;
  final Duration duration;
  final String location;
  final String description;

  /// 'Free' or a price such as 'EGP 650 / person'.
  final String price;
  final bool bookingRequired;

  /// Who it's for, e.g. 'Ages 4–10' or 'Adults'. Null means everyone.
  final String? audience;

  /// Where the event is on the resort map (used when the Map tab is ready).
  final String mapPlaceId;

  DateTime get end => start.add(duration);
}

/// A recurring event in the weekly programme.
class _Slot {
  const _Slot(this.weekdays, this.hour, this.minute, this.build);
  final Set<int> weekdays; // DateTime.monday (1) .. DateTime.sunday (7)
  final int hour;
  final int minute;
  final ResortEvent Function(DateTime start) build;
}

const _everyDay = {1, 2, 3, 4, 5, 6, 7};

final _weeklyProgramme = <_Slot>[
  _Slot(
    {1, 3, 5},
    9,
    0,
    (s) => ResortEvent(
      title: 'Kids swimming lessons',
      category: EventCategory.kids,
      icon: Icons.pool,
      start: s,
      duration: const Duration(minutes: 45),
      location: 'Kids pool',
      description:
          'Small-group lessons with a certified swim coach, '
          'grouped by level.',
      price: 'EGP 300 / child',
      bookingRequired: true,
      audience: 'Ages 5–12',
      mapPlaceId: 'kids_pool',
    ),
  ),
  _Slot(
    {6, 7},
    11,
    0,
    (s) => ResortEvent(
      title: 'Sandcastle competition',
      category: EventCategory.kids,
      icon: Icons.beach_access_outlined,
      start: s,
      duration: const Duration(minutes: 60),
      location: 'Main beach',
      description:
          'Buckets and spades provided. Prizes for the tallest, '
          'the most creative and the best team.',
      price: 'Free',
      audience: 'Ages 4–12',
      mapPlaceId: 'main_beach',
    ),
  ),
  _Slot(
    {2, 4, 6},
    17,
    0,
    (s) => ResortEvent(
      title: 'Treasure hunt',
      category: EventCategory.kids,
      icon: Icons.explore_outlined,
      start: s,
      duration: const Duration(minutes: 60),
      location: 'Kids club & gardens',
      description:
          'Follow the clues around the gardens to find the hidden '
          'treasure. Teams are formed on the day.',
      price: 'Free',
      audience: 'Ages 5–12',
      mapPlaceId: 'kids_club',
    ),
  ),
  _Slot(
    {4, 6},
    18,
    30,
    (s) => ResortEvent(
      title: 'Mini disco',
      category: EventCategory.kids,
      icon: Icons.celebration_outlined,
      start: s,
      duration: const Duration(minutes: 60),
      location: 'Clubhouse lawn',
      description:
          'Dance games, bubbles and party songs with the kids '
          'club team before dinner.',
      price: 'Free',
      audience: 'Ages 3–10',
      mapPlaceId: 'clubhouse_lawn',
    ),
  ),
  _Slot(
    {1, 3, 5, 6},
    7,
    30,
    (s) => ResortEvent(
      title: 'Morning run club',
      category: EventCategory.sports,
      icon: Icons.directions_run,
      start: s,
      duration: const Duration(minutes: 45),
      location: 'Beach promenade',
      description:
          'An easy-paced 5 km run along the shore with a coach. '
          'Meet at the promenade steps.',
      price: 'Free',
      mapPlaceId: 'beach_promenade',
    ),
  ),
  _Slot(
    _everyDay,
    10,
    0,
    (s) => ResortEvent(
      title: 'Yoga by the pool',
      category: EventCategory.wellness,
      icon: Icons.self_improvement,
      start: s,
      duration: const Duration(minutes: 60),
      location: 'Main pool · Clubhouse',
      description:
          'A relaxed flow session on the pool deck. Mats and water '
          'provided, all levels welcome.',
      price: 'Free',
      mapPlaceId: 'main_pool',
    ),
  ),
  _Slot(
    {2, 4, 6},
    11,
    30,
    (s) => ResortEvent(
      title: 'Aqua fit',
      category: EventCategory.wellness,
      icon: Icons.pool,
      start: s,
      duration: const Duration(minutes: 45),
      location: 'Swimmable lagoon',
      description:
          'Low-impact water workout to upbeat music, led by a '
          'certified trainer.',
      price: 'Free',
      audience: 'Ages 14+',
      mapPlaceId: 'lagoon',
    ),
  ),
  _Slot(
    {5, 6},
    15,
    0,
    (s) => ResortEvent(
      title: 'Padel tournament',
      category: EventCategory.sports,
      icon: Icons.sports_tennis,
      start: s,
      duration: const Duration(hours: 3),
      location: 'Sports courts',
      description:
          'Friendly doubles tournament with prizes for the top '
          'three teams. Rackets available at the courts.',
      price: 'Free',
      bookingRequired: true,
      audience: 'Adults',
      mapPlaceId: 'sports_courts',
    ),
  ),
  _Slot(
    {2, 4, 7},
    15,
    30,
    (s) => ResortEvent(
      title: 'Sunset beach volleyball',
      category: EventCategory.sports,
      icon: Icons.sports_volleyball,
      start: s,
      duration: const Duration(minutes: 75),
      location: 'Main beach',
      description:
          'Open games on the sand as the sun goes down. Join a team '
          'or bring your own.',
      price: 'Free',
      mapPlaceId: 'main_beach',
    ),
  ),
  _Slot(
    {1, 3, 5, 7},
    16,
    0,
    (s) => ResortEvent(
      title: 'Kids art workshop',
      category: EventCategory.kids,
      icon: Icons.palette_outlined,
      start: s,
      duration: const Duration(minutes: 90),
      location: 'Kids club',
      description:
          'Painting and crafts with sea-themed projects to take '
          'home. All materials included.',
      price: 'EGP 250 / child',
      bookingRequired: true,
      audience: 'Ages 4–10',
      mapPlaceId: 'kids_club',
    ),
  ),
  _Slot(
    {5},
    19,
    0,
    (s) => ResortEvent(
      title: 'Seafood BBQ night',
      category: EventCategory.dining,
      icon: Icons.outdoor_grill_outlined,
      start: s,
      duration: const Duration(hours: 3),
      location: 'Beach restaurant',
      description:
          'Fresh catch grilled on the beach with live cooking '
          'stations and desserts.',
      price: 'EGP 650 / person',
      bookingRequired: true,
      mapPlaceId: 'beach_restaurant',
    ),
  ),
  _Slot(
    {4, 7},
    19,
    30,
    (s) => ResortEvent(
      title: 'Live oud & acoustic evening',
      category: EventCategory.nightlife,
      icon: Icons.music_note_outlined,
      start: s,
      duration: const Duration(hours: 2),
      location: 'Clubhouse terrace',
      description:
          'Oud and acoustic guitar under the terrace lights, with '
          'mocktails from the bar.',
      price: 'Free',
      mapPlaceId: 'clubhouse_terrace',
    ),
  ),
  _Slot(
    {3, 6},
    20,
    0,
    (s) => ResortEvent(
      title: 'Movie night under the stars',
      category: EventCategory.family,
      icon: Icons.movie_outlined,
      start: s,
      duration: const Duration(hours: 2),
      location: 'Beach lawn cinema',
      description:
          'A family film on the big outdoor screen, with bean bags, '
          'blankets and fresh popcorn.',
      price: 'Free',
      mapPlaceId: 'beach_lawn',
    ),
  ),
  _Slot(
    {1, 5},
    21,
    0,
    (s) => ResortEvent(
      title: 'Bonfire & stargazing',
      category: EventCategory.nightlife,
      icon: Icons.local_fire_department_outlined,
      start: s,
      duration: const Duration(minutes: 90),
      location: 'Main beach',
      description:
          'Warm up by the fire while a guide points out the '
          'constellations over the sea.',
      price: 'Free',
      mapPlaceId: 'main_beach',
    ),
  ),
];

/// Every event from [today] through the next 6 days, in time order.
List<ResortEvent> eventsForWeek(DateTime today) {
  final events = <ResortEvent>[];
  for (var d = 0; d < 7; d++) {
    final day = DateTime(today.year, today.month, today.day + d);
    for (final slot in _weeklyProgramme) {
      if (slot.weekdays.contains(day.weekday)) {
        events.add(
          slot.build(
            DateTime(day.year, day.month, day.day, slot.hour, slot.minute),
          ),
        );
      }
    }
  }
  events.sort((a, b) => a.start.compareTo(b.start));
  return events;
}
