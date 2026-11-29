import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/customer_support_config.dart';
import '../data/more_sample_data.dart';
import '../services/request_center.dart';
import '../theme/portal_theme.dart';
import '../widgets/hap_ui.dart';
import 'my_requests_screen.dart';
import 'newsletter_screen.dart';
import 'site_visit_screen.dart';

/// Notification inbox: installment due, overdue / legal warning,
/// unit ready for site visits, project updates and request updates.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final center = NotificationCenter.instance;
    return ListenableBuilder(
      listenable: center,
      builder: (context, _) {
        final today = center.notices.where((n) => n.today).toList();
        final earlier = center.notices.where((n) => !n.today).toList();
        return HapPage(
          title: 'Notifications',
          actions: [
            if (center.unreadCount > 0)
              TextButton(
                onPressed: center.markAllRead,
                style: TextButton.styleFrom(foregroundColor: hapNavy),
                child: const Text(
                  'Mark all read',
                  style: TextStyle(
                    fontFamily: hapFont,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(width: 8),
          ],
          children: [
            if (today.isNotEmpty) ...[
              const HapSectionTitle('Today'),
              const SizedBox(height: 12),
              for (final n in today) _NoticeCard(notice: n),
              const SizedBox(height: 10),
            ],
            if (earlier.isNotEmpty) ...[
              const HapSectionTitle('Earlier'),
              const SizedBox(height: 12),
              for (final n in earlier) _NoticeCard(notice: n),
            ],
          ],
        );
      },
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice});
  final AppNotice notice;

  (IconData, Color) get _style => switch (notice.type) {
        NoticeType.installment => (Icons.payments_outlined, hapWarmGrey),
        NoticeType.legal => (Icons.warning_amber_rounded, hapMelon),
        NoticeType.unitReady => (Icons.villa_outlined, const Color(0xFF4E8F3A)),
        NoticeType.newsletter => (Icons.newspaper_outlined, hapNavy),
        NoticeType.request => (Icons.assignment_outlined, hapNavy),
      };

  (String, VoidCallback)? _action(BuildContext context) => switch (notice.type) {
        NoticeType.unitReady => (
            'Book site visit',
            () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const SiteVisitScreen(initialType: 'snagging'),
                  ),
                ),
          ),
        NoticeType.installment || NoticeType.legal => (
            'Contact Finance',
            () => launchUrl(
                  Uri(scheme: 'tel', path: SupportContact.hotline.value),
                ),
          ),
        NoticeType.newsletter => (
            'Read update',
            () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const NewsletterScreen(),
                  ),
                ),
          ),
        NoticeType.request => (
            'View request',
            () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const MyRequestsScreen(),
                  ),
                ),
          ),
      };

  @override
  Widget build(BuildContext context) {
    final center = NotificationCenter.instance;
    final unread = !center.isRead(notice);
    final (icon, color) = _style;
    final action = _action(context);
    final urgent = notice.type == NoticeType.legal;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: HapCard(
        padding: const EdgeInsets.all(16),
        color: urgent ? const Color(0xFFFFF4F1) : Colors.white,
        onTap: () => center.markRead(notice),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HapIconTile(icon, color: color, size: 46),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          notice.title,
                          style: TextStyle(
                            fontFamily: hapFont,
                            fontSize: 15,
                            fontWeight:
                                unread ? FontWeight.w700 : FontWeight.w600,
                            color: hapNavy,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        notice.when,
                        style: const TextStyle(
                          fontFamily: hapNumberFont,
                          fontSize: 11.5,
                          color: hapInk,
                        ),
                      ),
                      if (unread) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(top: 4),
                          decoration: const BoxDecoration(
                            color: hapMelon,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(notice.body, style: hapBody.copyWith(fontSize: 13.5)),
                  if (action != null) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () {
                        center.markRead(notice);
                        action.$2();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: urgent ? hapMelon : hapNavy,
                        side: BorderSide(
                          color: urgent
                              ? hapMelon.withValues(alpha: .5)
                              : hapLine,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        visualDensity: VisualDensity.compact,
                        textStyle: const TextStyle(
                          fontFamily: hapFont,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(action.$1),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
