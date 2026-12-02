import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_feature_registry.dart';
import '../config/app_services.dart';
import '../models/submissions.dart';
import '../services/request_center.dart';
import '../services/mock_auth_service.dart';
import '../theme/portal_theme.dart';
import '../widgets/hap_ui.dart';
import 'lost_found_screen.dart';
import 'my_requests_screen.dart';
import 'resale_screen.dart';
import 'technical_services_screen.dart';

/// Services tab: everything the resident can request, plus live tracking
/// of their open requests.
class ServicesTab extends StatefulWidget {
  const ServicesTab({super.key, this.auth});
  final MockAuthService? auth;
  @override
  State<ServicesTab> createState() => _ServicesTabState();
}

class _Service {
  const _Service(
    this.icon,
    this.title,
    this.caption,
    this.open, {
    this.keywords = '',
  });
  final IconData icon;
  final String title;
  final String caption;
  final void Function(BuildContext) open;
  final String keywords;
}

void _push(BuildContext c, Widget page) =>
    Navigator.push(c, MaterialPageRoute<void>(builder: (_) => page));

final _appointments = [
  _Service(
    Icons.construction_outlined,
    'Site visit',
    'Construction updates & snagging',
    (c) => Navigator.pushNamed(c, '/site-visit'),
    keywords: 'construction snagging inspection زيارة موقع معاينة',
  ),
  _Service(
    Icons.storefront_outlined,
    'Department appointment',
    'Book a time at our office',
    (c) => Navigator.pushNamed(c, appointmentFeature.route),
    keywords: 'appointment branch office meeting ميعاد حجز فرع',
  ),
];
final _main = [
  _Service(
    Icons.build_outlined,
    'Technical request',
    'Violations, modifications, handover, parking',
    (c) => _push(c, const TechnicalServicesScreen()),
    keywords: 'violation modification handover parking core shell maintenance صيانة مخالفة تعديلات استلام جراج',
  ),
  _Service(
    Icons.sell_outlined,
    'Resale',
    'Sell your unit with us',
    (c) => _push(c, const ResaleScreen()),
    keywords: 'sell resale بيع',
  ),
];

final _direct = [
  for (final s in AppService.values)
    _Service(Icons.assignment_outlined, s.label, s.actions.join(' / '), (c) {
      if (s == AppService.complaint) {
        Navigator.pushNamed(
          c,
          feedbackFeature.route,
          arguments: SubmissionType.complaint,
        );
      } else {
        Navigator.pushNamed(c, '/direct-request', arguments: s);
      }
    }),
];
final _other = [
  _Service(
    Icons.calendar_month_outlined,
    'Plan my stay',
    'Tell us when you’re arriving',
    (c) => Navigator.pushNamed(c, stayFeature.route),
    keywords: 'stay arrival إقامة وصول',
  ),
  _Service(
    Icons.travel_explore_outlined,
    'Lost & found',
    'Find or report a lost item',
    (c) => _push(c, const LostFoundScreen()),
    keywords: 'lost found مفقودات',
  ),
];

class _ServicesTabState extends State<ServicesTab> {
  late final MockAuthService _fallbackAuth = MockAuthService()
    ..login(MockAuthService.demoResident.phone, MockAuthService.demoPassword);
  String _query = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _match(_Service s) {
    final q = _query.trim().toLowerCase();
    return q.isEmpty ||
        s.title.toLowerCase().contains(q) ||
        s.caption.toLowerCase().contains(q) ||
        s.keywords.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final appointments = _appointments.where(_match).toList();
    final direct = _direct.where(_match).toList();
    final main = _main.where(_match).toList();
    final other = _other.where(_match).toList();
    final searching = _query.trim().isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: hapCanvas,
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Navy header with search.
            Container(
              padding: EdgeInsets.fromLTRB(20, top + 22, 20, 24),
              decoration: const BoxDecoration(
                color: hapNavy,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: const Text(
                          'Services',
                          style: TextStyle(
                            fontFamily: hapHeadlineFont,
                            fontSize: 32,
                            letterSpacing: 1.2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'How can we help you today?',
                        style: TextStyle(
                          fontFamily: hapFont,
                          fontSize: 14.5,
                          color: hapWarmGrey,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _search,
                        onChanged: (v) => setState(() => _query = v),
                        style: const TextStyle(
                          fontFamily: hapFont,
                          color: hapNavy,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search services',
                          hintStyle: TextStyle(
                            fontFamily: hapFont,
                            color: hapInk.withValues(alpha: .7),
                          ),
                          prefixIcon: const Icon(Icons.search, color: hapNavy),
                          suffixIcon: searching
                              ? IconButton(
                                  tooltip: 'Clear',
                                  icon: const Icon(Icons.close, color: hapInk),
                                  onPressed: () => setState(() {
                                    _search.clear();
                                    _query = '';
                                  }),
                                )
                              : null,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 15,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!searching)
                        ...[
                          _ActiveRequests(auth: widget.auth ?? _fallbackAuth),
                        ],
                      if (appointments.isNotEmpty) ...[
                        const HapSectionTitle('Book an Appointment'),
                        const SizedBox(height: 12),
                        _MainGrid(services: appointments),
                        const SizedBox(height: 26),
                      ],
                      if (direct.isNotEmpty) ...[
                        const HapSectionTitle('App Services'),
                        const SizedBox(height: 12),
                        for (final s in direct) ...[
                          _Row(service: s),
                          const SizedBox(height: 10),
                        ],
                      ],
                      if (main.isNotEmpty) ...[
                        const HapSectionTitle('Request a service'),
                        const SizedBox(height: 12),
                        _MainGrid(services: main),
                        const SizedBox(height: 26),
                      ],
                      if (other.isNotEmpty) ...[
                        const HapSectionTitle('Also for you'),
                        const SizedBox(height: 12),
                        for (final s in other) ...[
                          _Row(service: s),
                          const SizedBox(height: 10),
                        ],
                      ],
                      if (main.isEmpty &&
                          other.isEmpty &&
                          appointments.isEmpty &&
                          direct.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Text(
                            'No matching service.\nTry another word or call us on 19172.',
                            textAlign: TextAlign.center,
                            style: hapBody,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Four main services as large tappable cards (2 per row).
class _MainGrid extends StatelessWidget {
  const _MainGrid({required this.services});
  final List<_Service> services;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, size) {
        const gap = 12.0;
        final w = (size.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final s in services)
              SizedBox(
                width: w,
                child: HapCard(
                  padding: const EdgeInsets.all(16),
                  onTap: () => s.open(context),
                  child: SizedBox(
                    height: 116,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: hapNavy,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(s.icon, color: hapWarmGrey, size: 23),
                        ),
                        const Spacer(),
                        Text(
                          s.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: hapFont,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: hapNavy,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: hapFont,
                            fontSize: 12,
                            height: 1.3,
                            color: hapInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.service});
  final _Service service;
  @override
  Widget build(BuildContext context) {
    return HapCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: () => service.open(context),
      child: Row(
        children: [
          HapIconTile(service.icon, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(service.title, style: hapLabel),
                if (service.caption.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    service.caption,
                    style: const TextStyle(
                      fontFamily: hapFont,
                      fontSize: 12.5,
                      color: hapInk,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: hapWarmGrey),
        ],
      ),
    );
  }
}

/// Horizontal strip of the resident's open requests with status.
class _ActiveRequests extends StatelessWidget {
  const _ActiveRequests({this.auth});
  final MockAuthService? auth;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RequestCenter.instance,
      builder: (context, _) {
        final open = RequestCenter.instance.items
            .where((r) => r.status != RequestStatus.closed)
            .toList();
        if (open.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HapSectionTitle(
              'My open requests',
              trailing: TextButton(
                onPressed: () =>
                    _push(context, MyRequestsScreen(auth: auth)),
                style: TextButton.styleFrom(
                  foregroundColor: hapNavy,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text(
                  'See all',
                  style: TextStyle(
                    fontFamily: hapFont,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 108,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: open.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final r = open[i];
                  return SizedBox(
                    width: 250,
                    child: HapCard(
                      padding: const EdgeInsets.all(16),
                      color: hapNavy,
                      onTap: () =>
                          _push(context, MyRequestsScreen(auth: auth)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  r.reference,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: hapNumberFont,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: hapWarmGrey,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  r.status.label,
                                  style: const TextStyle(
                                    fontFamily: hapFont,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            r.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: hapFont,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          if (r.scheduledFor != null)
                            Text(
                              r.scheduledFor!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: hapFont,
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: .7),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 26),
          ],
        );
      },
    );
  }
}
