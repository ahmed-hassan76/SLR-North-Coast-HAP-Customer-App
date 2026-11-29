import 'package:material_ui/material_ui.dart';

import '../config/appointment_config.dart';
import '../data/home_sample_data.dart';
import '../data/more_sample_data.dart';
import '../services/request_center.dart';
import '../theme/portal_theme.dart';
import '../widgets/hap_ui.dart';

/// Book a site visit with a crew. Each visit type (construction update,
/// snagging) has its own slots and duration.
class SiteVisitScreen extends StatefulWidget {
  const SiteVisitScreen({super.key, this.initialType});
  final String? initialType;
  @override
  State<SiteVisitScreen> createState() => _SiteVisitScreenState();
}

class _SiteVisitScreenState extends State<SiteVisitScreen> {
  late SiteVisitType _type = siteVisitTypes.firstWhere(
    (t) => t.id == widget.initialType,
    orElse: () => siteVisitTypes.first,
  );
  late final List<DateTime> _days = _nextWorkingDays(14);
  late DateTime _day = _days.first;
  int? _slot;
  int _guests = 1;
  final _notes = TextEditingController();

  static List<DateTime> _nextWorkingDays(int count) {
    final out = <DateTime>[];
    var d = DateTime.now().add(const Duration(days: 1));
    d = DateTime(d.year, d.month, d.day);
    while (out.length < count) {
      if (AppointmentConfig.isWorkingDay(d)) out.add(d);
      d = d.add(const Duration(days: 1));
    }
    return out;
  }

  /// Sample availability: some slots are already taken.
  bool _isFull(DateTime day, int slot) =>
      (day.day * 7 + slot ~/ 30 + _type.id.length) % 5 == 0;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  String _dayLabel(DateTime d) {
    const w = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return w[d.weekday - 1];
  }

  String _monthLabel(DateTime d) {
    const m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return m[d.month - 1];
  }

  void _book() {
    final slot = _slot!;
    final when =
        '${_dayLabel(_day)} ${_day.day} ${_monthLabel(_day)}, ${AppointmentConfig.range(slot, slot + _type.durationMinutes)}';
    final r = RequestCenter.instance.add(
      kind: RequestKind.siteVisit,
      title: '${_type.name} visit',
      details:
          '$_guests visitor${_guests > 1 ? 's' : ''}${_notes.text.trim().isEmpty ? '' : '\n${_notes.text.trim()}'}',
      scheduledFor: when,
    );
    showHapSuccess(
      context,
      title: 'Visit booked',
      message:
          '$when\nPlease arrive 10 minutes early at the site office and bring your ID.',
      reference: r.reference,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = sampleUnitReadyForVisits;
    return HapPage(
      title: 'Site visits',
      subtitle: 'Visit ${sampleUnit.code} with our site crew.',
      bottom: HapButton(
        label: _slot == null ? 'Choose a time' : 'Book visit',
        onPressed: _slot == null ? null : _book,
      ),
      children: [
        const HapSectionTitle('Type of visit'),
        const SizedBox(height: 12),
        for (final t in siteVisitTypes) ...[
          _TypeCard(
            type: t,
            selected: t == _type,
            enabled: !t.needsReadyUnit || ready,
            onTap: () => setState(() {
              _type = t;
              _slot = null;
            }),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 12),
        const HapSectionTitle('Day'),
        const SizedBox(height: 12),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _days.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final d = _days[i];
              final sel = d == _day;
              return Semantics(
                selected: sel,
                button: true,
                child: Material(
                  color: sel ? hapNavy : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => setState(() {
                      _day = d;
                      _slot = null;
                    }),
                    child: Container(
                      width: 62,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: sel ? hapNavy : hapLine),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _dayLabel(d),
                            style: TextStyle(
                              fontFamily: hapFont,
                              fontSize: 12,
                              color: sel ? hapWarmGrey : hapInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${d.day}',
                            style: TextStyle(
                              fontFamily: hapNumberFont,
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: sel ? Colors.white : hapNavy,
                            ),
                          ),
                          Text(
                            _monthLabel(d),
                            style: TextStyle(
                              fontFamily: hapFont,
                              fontSize: 11,
                              color: sel ? Colors.white70 : hapInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        HapSectionTitle(
          'Available times',
          trailing: Text(
            '${_type.durationMinutes} min',
            style: const TextStyle(
              fontFamily: hapNumberFont,
              fontSize: 12.5,
              color: hapInk,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final s in _type.slots)
              HapChoice(
                label: AppointmentConfig.formatTime(s),
                icon: Icons.schedule,
                selected: _slot == s,
                enabled: !_isFull(_day, s),
                onTap: () => setState(() => _slot = s),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Crossed-out times are fully booked.',
          style: hapBody.copyWith(fontSize: 12.5),
        ),
        const SizedBox(height: 24),
        const HapSectionTitle('Visitors'),
        const SizedBox(height: 12),
        Row(
          children: [
            Text('Number of visitors', style: hapLabel),
            const Spacer(),
            IconButton.outlined(
              tooltip: 'Fewer visitors',
              onPressed: _guests > 1 ? () => setState(() => _guests--) : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 40,
              child: Text(
                '$_guests',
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
              tooltip: 'More visitors',
              onPressed: _guests < 4 ? () => setState(() => _guests++) : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _notes,
          minLines: 2,
          maxLines: 4,
          style: const TextStyle(fontFamily: hapFont, color: hapNavy),
          decoration: hapField(
            'Notes (optional)',
            hint: 'Anything the crew should prepare?',
          ),
        ),
      ],
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.type,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });
  final SiteVisitType type;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Opacity(
        opacity: enabled ? 1 : .5,
        child: Material(
          color: selected ? hapNavy : Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: enabled ? onTap : null,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: selected ? hapNavy : hapLine),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: .1)
                          : hapWarmTint,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      type.icon,
                      color: selected ? hapWarmGrey : hapNavy,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          type.name,
                          style: TextStyle(
                            fontFamily: hapFont,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : hapNavy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          enabled
                              ? type.description
                              : 'Available once your unit is ready for site visits.',
                          style: TextStyle(
                            fontFamily: hapFont,
                            fontSize: 13,
                            height: 1.4,
                            color: selected
                                ? Colors.white.withValues(alpha: .75)
                                : hapInk,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${type.durationMinutes} min · ${type.slots.length} slots a day',
                          style: TextStyle(
                            fontFamily: hapNumberFont,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? hapWarmGrey : hapWarmGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    const Icon(Icons.check_circle, color: hapWarmGrey),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
