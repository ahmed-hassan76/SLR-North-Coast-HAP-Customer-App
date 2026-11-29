// SAMPLE DATA for the More-tab services (prototype only).
// Replace with data from the CRM / backend later.

import 'package:material_ui/material_ui.dart';

// ───────────── Technical services (CRM) ─────────────

class TechnicalService {
  const TechnicalService(this.id, this.name, this.description, this.icon,
      {this.team = 'Technical team'});
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final String team;
}

const technicalServices = [
  TechnicalService(
    'violation',
    'Violation orders',
    'Follow up on or respond to a violation notice for your unit.',
    Icons.gavel_outlined,
  ),
  TechnicalService(
    'mod-finished',
    'Modifications – fully finished',
    'Request approval for changes to a fully finished unit.',
    Icons.handyman_outlined,
  ),
  TechnicalService(
    'handover',
    'Handover inquiries',
    'Questions about your handover date, documents or process.',
    Icons.key_outlined,
  ),
  TechnicalService(
    'mod-core-shell',
    'Modifications – core & shell (after handover)',
    'Submit works for a core & shell unit after handover.',
    Icons.architecture_outlined,
  ),
  TechnicalService(
    'parking',
    'Parking',
    'Parking allocation and requests.',
    Icons.local_parking_outlined,
    team: 'Sales team',
  ),
];

// ───────────── Site visits (crew slots) ─────────────

class SiteVisitType {
  const SiteVisitType({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.durationMinutes,
    required this.slots,
    this.needsReadyUnit = false,
  });
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final int durationMinutes;

  /// Start times in minutes after midnight — each crew has its own slots.
  final List<int> slots;
  final bool needsReadyUnit;
}

const siteVisitTypes = [
  SiteVisitType(
    id: 'construction',
    name: 'Construction update',
    description: 'Walk the site with our engineer and see your unit’s progress.',
    icon: Icons.construction_outlined,
    durationMinutes: 45,
    slots: [10 * 60, 12 * 60, 14 * 60],
  ),
  SiteVisitType(
    id: 'snagging',
    name: 'Snagging',
    description:
        'Inspect your finished unit with our team and list anything to fix before handover.',
    icon: Icons.fact_check_outlined,
    durationMinutes: 90,
    slots: [9 * 60, 11 * 60 + 30, 14 * 60],
    needsReadyUnit: true,
  ),
];

/// Whether the resident's unit is ready for site visits (snagging).
const sampleUnitReadyForVisits = true;

// ───────────── Lost & found ─────────────

enum ItemCategory { phone, keys, wallet, bag, kids, other }

extension ItemCategoryX on ItemCategory {
  String get label => switch (this) {
        ItemCategory.phone => 'Phone',
        ItemCategory.keys => 'Keys',
        ItemCategory.wallet => 'Wallet',
        ItemCategory.bag => 'Bag',
        ItemCategory.kids => 'Kids',
        ItemCategory.other => 'Other',
      };
  IconData get icon => switch (this) {
        ItemCategory.phone => Icons.phone_iphone,
        ItemCategory.keys => Icons.vpn_key_outlined,
        ItemCategory.wallet => Icons.account_balance_wallet_outlined,
        ItemCategory.bag => Icons.backpack_outlined,
        ItemCategory.kids => Icons.toys_outlined,
        ItemCategory.other => Icons.category_outlined,
      };
}

class FoundItem {
  const FoundItem(this.id, this.name, this.category, this.where, this.when);
  final String id;
  final String name;
  final ItemCategory category;
  final String where;
  final String when;
}

const sampleFoundItems = [
  FoundItem('F-311', 'Black sunglasses (Ray-Ban)', ItemCategory.other,
      'Main beach – near lifeguard tower 2', 'Today, 1:20 PM'),
  FoundItem('F-309', 'Car key – Toyota', ItemCategory.keys,
      'Clubhouse parking', 'Yesterday'),
  FoundItem('F-305', 'Kids’ blue floaties', ItemCategory.kids,
      'Lagoon pool', '26 Nov'),
  FoundItem('F-302', 'Brown leather wallet', ItemCategory.wallet,
      'Gym reception', '25 Nov'),
  FoundItem('F-298', 'iPhone in a clear case', ItemCategory.phone,
      'Beach restaurant', '24 Nov'),
  FoundItem('F-290', 'Grey beach bag', ItemCategory.bag,
      'Kids’ area', '22 Nov'),
];

const lostFoundDesk = 'Security office · Clubhouse ground floor · 24/7';

// ───────────── Newsletter ─────────────

enum NewsCategory { construction, community, amenities, announcement }

extension NewsCategoryX on NewsCategory {
  String get label => switch (this) {
        NewsCategory.construction => 'Construction',
        NewsCategory.community => 'Community',
        NewsCategory.amenities => 'Amenities',
        NewsCategory.announcement => 'Announcement',
      };
  IconData get icon => switch (this) {
        NewsCategory.construction => Icons.construction_outlined,
        NewsCategory.community => Icons.groups_outlined,
        NewsCategory.amenities => Icons.pool_outlined,
        NewsCategory.announcement => Icons.campaign_outlined,
      };
}

class NewsIssue {
  const NewsIssue({
    required this.id,
    required this.date,
    required this.category,
    required this.title,
    required this.summary,
    required this.body,
  });
  final String id;
  final String date;
  final NewsCategory category;
  final String title;
  final String summary;
  final String body;
}

const sampleNewsletter = [
  NewsIssue(
    id: 'n-14',
    date: '27 Nov 2026',
    category: NewsCategory.construction,
    title: 'Phase B finishing works reach 85%',
    summary: 'Facades are complete and interior finishing is moving ahead of plan.',
    body:
        'Facade works across Phase B are now complete, and interior finishing has reached 85%. '
        'Landscaping of the central lagoon walkway starts next week. '
        'Owners in Phase B will receive snagging invitations as each building is ready.',
  ),
  NewsIssue(
    id: 'n-13',
    date: '20 Nov 2026',
    category: NewsCategory.amenities,
    title: 'Lagoon pool opens for the winter season',
    summary: 'Heated lagoon pool hours: 9:00 AM – 6:00 PM daily.',
    body:
        'The heated lagoon pool is now open for the winter season, every day from 9:00 AM to 6:00 PM. '
        'Towels are available at the pool kiosk. Children under 12 must be accompanied by an adult.',
  ),
  NewsIssue(
    id: 'n-12',
    date: '12 Nov 2026',
    category: NewsCategory.announcement,
    title: 'Electricity connection completed in Phase A',
    summary: 'All Phase A villas are now connected to the main grid.',
    body:
        'All Phase A villas have been connected to the main electricity grid. '
        'Gas connection works are scheduled to start in December. '
        'You will receive a notification once your unit is connected.',
  ),
  NewsIssue(
    id: 'n-11',
    date: '2 Nov 2026',
    category: NewsCategory.community,
    title: 'Swan Lake beach clean-up – thank you!',
    summary: 'Over 120 residents joined our first community beach clean-up.',
    body:
        'Thank you to the more than 120 residents and families who joined the beach clean-up. '
        'The next community event is the Winter Bazaar at the clubhouse – see the Entertainment tab for details.',
  ),
];

// ───────────── Notifications ─────────────

enum NoticeType { installment, legal, unitReady, newsletter, request }

class AppNotice {
  const AppNotice({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.when,
    this.today = false,
  });
  final String id;
  final NoticeType type;
  final String title;
  final String body;
  final String when;
  final bool today;
}

const sampleNotices = [
  AppNotice(
    id: 'nt-6',
    type: NoticeType.unitReady,
    title: 'Your unit is ready for site visits',
    body:
        'Villa B-214 is ready for snagging. Book a visit with our team to inspect your unit before handover.',
    when: '10:15 AM',
    today: true,
  ),
  AppNotice(
    id: 'nt-5',
    type: NoticeType.installment,
    title: 'Installment due in 17 days',
    body: 'Installment 9 of 16 (EGP 425,000) is due on 15 Dec 2026.',
    when: '9:00 AM',
    today: true,
  ),
  AppNotice(
    id: 'nt-4',
    type: NoticeType.legal,
    title: 'Overdue payment – action required',
    body:
        'A payment on your account is overdue. Please settle it or contact Finance within 14 days to avoid legal action.',
    when: 'Yesterday',
  ),
  AppNotice(
    id: 'nt-3',
    type: NoticeType.newsletter,
    title: 'New project update',
    body: 'Phase B finishing works reach 85%.',
    when: '27 Nov',
  ),
  AppNotice(
    id: 'nt-2',
    type: NoticeType.request,
    title: 'Request TS-24790 updated',
    body: 'Your handover inquiry is now In progress.',
    when: '25 Nov',
  ),
];
