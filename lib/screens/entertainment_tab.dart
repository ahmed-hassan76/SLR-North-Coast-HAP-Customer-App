import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/events_sample_data.dart';
import '../services/weather_service.dart';
import '../theme/portal_theme.dart';
import '../widgets/portal_layout.dart';
import 'map_tab.dart' show mapFocusRequest;

/// Entertainment tab: what's on at Swan Lake this week.
/// Up next, a 7-day strip, category filters, and one card per event.
class EntertainmentTab extends StatefulWidget {
  const EntertainmentTab({super.key});

  @override
  State<EntertainmentTab> createState() => _EntertainmentTabState();
}

class _EntertainmentTabState extends State<EntertainmentTab> {
  int _day = 0; // 0 = today
  EventCategory? _category; // null = all
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Keep "Starts in…", "Happening now" and "Ended" up to date.
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Resort time, so it's right even if the phone is in another time zone.
    final now = WeatherService.instance.current.resortNow;
    final today = DateTime(now.year, now.month, now.day);
    final events = eventsForWeek(today);
    final days = [
      for (var d = 0; d < 7; d++)
        DateTime(today.year, today.month, today.day + d),
    ];

    ResortEvent? next;
    for (final e in events) {
      if (e.end.isAfter(now)) {
        next = e;
        break;
      }
    }

    final selectedDay = days[_day];
    final shown = [
      for (final e in events)
        if (_sameDay(e.start, selectedDay) &&
            (_category == null || e.category == _category))
          e,
    ];

    return PortalScaffold(
      maxWidth: 760,
      showHelpButtons: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: const Text(
              'Entertainment',
              style: TextStyle(
                fontFamily: hapHeadlineFont,
                fontSize: 28,
                letterSpacing: 1.2,
                color: hapNavy,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "What's on at Swan Lake this week",
            style: TextStyle(fontFamily: hapFont, fontSize: 15, color: hapInk),
          ),
          if (next != null) ...[
            const SizedBox(height: 20),
            _FeaturedEvent(event: next, now: now, today: today),
          ],
          const SizedBox(height: 26),
          _DayStrip(
            days: days,
            selected: _day,
            counts: [
              for (final d in days)
                events.where((e) => _sameDay(e.start, d)).length,
            ],
            onSelect: (i) => setState(() => _day = i),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in <EventCategory?>[null, ...EventCategory.values])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(c?.label ?? 'All'),
                      selected: _category == c,
                      onSelected: (_) => setState(() => _category = c),
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        fontFamily: hapFont,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _category == c ? Colors.white : hapNavy,
                      ),
                      selectedColor: hapNavy,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: _category == c ? hapNavy : hapLine,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (shown.isEmpty)
            _EmptyDay(filtered: _category != null)
          else
            for (final e in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _EventCard(event: e, now: now),
              ),
        ],
      ),
    );
  }
}

// ───────────────────────── Helpers ─────────────────────────

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _clock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

String _dayLabel(DateTime day, DateTime today) {
  final diff = DateTime(day.year, day.month, day.day).difference(today).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  return '${_weekdays[day.weekday - 1]} ${day.day}';
}

String _length(Duration d) {
  if (d.inMinutes < 60) return '${d.inMinutes} min';
  final m = d.inMinutes % 60;
  return m == 0 ? '${d.inHours} h' : '${d.inHours} h $m min';
}

String _startsIn(ResortEvent e, DateTime now, DateTime today) {
  if (!now.isBefore(e.start)) return 'Happening now';
  final mins = e.start.difference(now).inMinutes;
  if (_sameDay(e.start, now) && mins < 60) return 'Starts in ${mins + 1} min';
  if (_sameDay(e.start, now) && mins < 180) {
    final h = mins ~/ 60, m = mins % 60;
    return m == 0 ? 'Starts in $h h' : 'Starts in $h h $m min';
  }
  return '${_dayLabel(e.start, today)} · ${_clock(e.start)}';
}

/// Category colours, all from the HAP brand book: Navy, Melon, Warm Grey,
/// Pear and Violet (deeper tones where white text sits on them).
List<Color> _categoryColors(EventCategory c) => switch (c) {
  EventCategory.wellness => const [hapNavy, Color(0xFF12407A)], // Navy
  EventCategory.kids => const [Color(0xFFB8381D), Color(0xFFE5583B)], // Melon
  EventCategory.family => const [
    Color(0xFF7A5C44),
    Color(0xFFA3826A),
  ], // Warm Grey
  EventCategory.sports => const [Color(0xFF5F5F12), Color(0xFF7A7A1B)], // Pear
  EventCategory.nightlife => const [Color(0xFF3A2E9E), hapViolet], // Violet
  EventCategory.dining => const [
    Color(0xFF5E4534),
    Color(0xFF8C6A4F),
  ], // deep Warm Grey
};

// ───────────────────────── Up next ─────────────────────────

class _FeaturedEvent extends StatelessWidget {
  const _FeaturedEvent({
    required this.event,
    required this.now,
    required this.today,
  });
  final ResortEvent event;
  final DateTime now;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final colors = _categoryColors(event.category);
    final live = !now.isBefore(event.start);
    return Semantics(
      container: true,
      label:
          'Up next: ${event.title}, ${_startsIn(event, now, today)}, '
          '${event.location}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          ),
          child: Stack(
            children: [
              // Large faint icon as artwork.
              PositionedDirectional(
                end: -18,
                bottom: -24,
                child: Icon(
                  event.icon,
                  size: 170,
                  color: Colors.white.withValues(alpha: .10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'UP NEXT',
                          style: TextStyle(
                            fontFamily: hapFont,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.4,
                            color: Color(0xFFF1D7B0),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: live
                                ? const Color(0xFF5DBB63)
                                : Colors.white.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _startsIn(event, now, today),
                            style: const TextStyle(
                              fontFamily: hapFont,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      event.title,
                      style: const TextStyle(
                        fontFamily: hapHeadlineFont,
                        fontSize: 24,
                        height: 1.15,
                        letterSpacing: .6,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _InfoLine(
                      icon: Icons.schedule,
                      text: '${_clock(event.start)} – ${_clock(event.end)}',
                      color: Colors.white,
                    ),
                    const SizedBox(height: 4),
                    _InfoLine(
                      icon: Icons.place_outlined,
                      text: event.location,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 16),
                    _MapButton(onDark: true, placeId: event.mapPlaceId),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Day strip ─────────────────────────

class _DayStrip extends StatelessWidget {
  const _DayStrip({
    required this.days,
    required this.selected,
    required this.counts,
    required this.onSelect,
  });
  final List<DateTime> days;
  final int selected;
  final List<int> counts;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final d = days[i];
          final on = i == selected;
          final top = i == 0 ? 'Today' : _weekdays[d.weekday - 1];
          return Semantics(
            button: true,
            selected: on,
            label:
                '${i == 0 ? 'Today' : _dayLabel(d, days.first)}, '
                '${counts[i]} events',
            excludeSemantics: true,
            child: InkWell(
              onTap: () => onSelect(i),
              borderRadius: BorderRadius.circular(18),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 64,
                decoration: BoxDecoration(
                  color: on ? hapNavy : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: on ? hapNavy : hapLine),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      top,
                      style: TextStyle(
                        fontFamily: hapFont,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: on ? const Color(0xFFF1D7B0) : hapInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${d.day}',
                      style: TextStyle(
                        fontFamily: hapNumberFont,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: on ? Colors.white : hapNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${counts[i]} events',
                      style: TextStyle(
                        fontFamily: hapFont,
                        fontSize: 10.5,
                        color: on ? Colors.white70 : hapInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ───────────────────────── Event card ─────────────────────────

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.now});
  final ResortEvent event;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final ended = !event.end.isAfter(now);
    final live = !ended && !now.isBefore(event.start);
    final colors = _categoryColors(event.category);
    final t = _clock(event.start).split(' '); // ['10:00', 'AM']

    final tags = <String>[
      event.price,
      if (event.bookingRequired) 'Booking required',
      if (event.audience != null) event.audience!,
    ];

    return Opacity(
      opacity: ended ? .55 : 1,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: live ? const Color(0xFF5DBB63) : hapLine),
          boxShadow: [
            BoxShadow(
              color: hapNavy.withValues(alpha: .05),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Time column.
              SizedBox(
                width: 62,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t[0],
                      style: const TextStyle(
                        fontFamily: hapNumberFont,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: hapNavy,
                      ),
                    ),
                    Text(
                      t[1],
                      style: const TextStyle(
                        fontFamily: hapFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: hapInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _length(event.duration),
                      style: const TextStyle(
                        fontFamily: hapFont,
                        fontSize: 11.5,
                        color: hapInk,
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, color: hapLine),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: colors,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            event.icon,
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
                                event.title,
                                style: const TextStyle(
                                  fontFamily: hapFont,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: hapNavy,
                                ),
                              ),
                              Text(
                                event.category.label.toUpperCase(),
                                style: TextStyle(
                                  fontFamily: hapFont,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.6,
                                  color: colors.first,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (live || ended)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: live
                                  ? const Color(0xFF5DBB63)
                                        .withValues(alpha: .14)
                                  : hapWarmTint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              live ? 'Now' : 'Ended',
                              style: TextStyle(
                                fontFamily: hapFont,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: live ? const Color(0xFF2E7D32) : hapInk,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _InfoLine(
                      icon: Icons.place_outlined,
                      text: event.location,
                      color: hapInk,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      event.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: hapFont,
                        fontSize: 13,
                        height: 1.4,
                        color: hapInk,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final tag in tags)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: hapWarmTint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(
                                fontFamily: hapFont,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: hapNavy,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _MapButton(onDark: false, placeId: event.mapPlaceId),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.text,
    required this.color,
  });
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: color.withValues(alpha: .85)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: hapFont,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: color.withValues(alpha: .92),
            ),
          ),
        ),
      ],
    );
  }
}

/// "View on map": opens the Map tab focused on the event's venue.
class _MapButton extends StatelessWidget {
  const _MapButton({required this.onDark, required this.placeId});
  final bool onDark;
  final String placeId;

  @override
  Widget build(BuildContext context) {
    final fg = onDark ? Colors.white : hapNavy;
    return OutlinedButton.icon(
      onPressed: () => mapFocusRequest.value = placeId,
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        side: BorderSide(
          color: onDark ? Colors.white.withValues(alpha: .5) : hapLine,
        ),
        shape: const StadiumBorder(),
      ),
      icon: const Icon(Icons.map_outlined, size: 16),
      label: const Text(
        'View on map',
        style: TextStyle(
          fontFamily: hapFont,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.filtered});
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          const Icon(Icons.event_busy_outlined, size: 34, color: hapInk),
          const SizedBox(height: 10),
          Text(
            filtered
                ? 'No events in this category on this day'
                : 'No events on this day',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: hapFont,
              fontSize: 14,
              color: hapInk,
            ),
          ),
        ],
      ),
    );
  }
}
