import 'package:material_ui/material_ui.dart';

import '../config/app_feature_registry.dart';
import '../services/request_center.dart';
import '../theme/portal_theme.dart';
import '../widgets/hap_ui.dart';

/// All requests the resident submitted from the More tab, with status.
class MyRequestsScreen extends StatelessWidget {
  const MyRequestsScreen({super.key});

  static IconData _icon(RequestKind k) => switch (k) {
    RequestKind.direct => Icons.assignment_outlined,
    RequestKind.technical => Icons.build_outlined,
    RequestKind.siteVisit => Icons.construction_outlined,
    RequestKind.resale => Icons.sell_outlined,
    RequestKind.lostItem => Icons.search,
    RequestKind.claim => Icons.inventory_2_outlined,
  };

  static Color _statusColor(RequestStatus s) => switch (s) {
    RequestStatus.pendingFollowUp || RequestStatus.submitted => hapWarmGrey,
    RequestStatus.inProgress => const Color(0xFF2F6DB5),
    RequestStatus.scheduled => const Color(0xFF4E8F3A),
    RequestStatus.closed => hapInk,
  };

  String _date(DateTime d) {
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${m[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RequestCenter.instance,
      builder: (context, _) {
        final items = RequestCenter.instance.items;
        return HapPage(
          title: 'My requests',
          subtitle: 'Track everything you’ve asked us for.',
          children: [
            TextButton(
              onPressed: () =>
                  Navigator.pushNamed(context, myAppointmentsFeature.route),
              child: const Text('View department and site appointments'),
            ),
            if (RequestCenter.instance.loadError case final error?) Text(error),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Text(
                  'No requests yet.',
                  textAlign: TextAlign.center,
                  style: hapBody,
                ),
              ),
            for (final r in items) ...[
              HapCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HapIconTile(_icon(r.kind), size: 46),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(r.title, style: hapLabel)),
                              HapBadge(
                                r.status.label,
                                color: _statusColor(r.status),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (r.action != null) Text(r.action!, style: hapBody),
                          if (r.scheduledFor != null) ...[
                            Row(
                              children: [
                                const Icon(
                                  Icons.event,
                                  size: 15,
                                  color: hapWarmGrey,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    r.scheduledFor!,
                                    style: const TextStyle(
                                      fontFamily: hapNumberFont,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: hapNavy,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            r.details,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: hapBody.copyWith(fontSize: 13, height: 1.4),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${r.reference} · ${_date(r.createdAt)}',
                            style: const TextStyle(
                              fontFamily: hapNumberFont,
                              fontSize: 11.5,
                              color: hapWarmGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}
