import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_feature_registry.dart';
import '../config/customer_support_config.dart';
import '../data/home_sample_data.dart';
import '../models/resident.dart';
import '../services/request_center.dart';
import '../services/mock_auth_service.dart';
import '../theme/portal_theme.dart';
import '../widgets/customer_assistant.dart';
import '../widgets/hap_ui.dart';
import 'my_requests_screen.dart';
import 'newsletter_screen.dart';
import 'notifications_screen.dart';

/// More tab: a short, clean list — your activity, updates, help.
/// (Service requests live in the Services tab.)
class MoreTab extends StatelessWidget {
  const MoreTab({
    super.key,
    required this.resident,
    required this.onLogout,
    this.auth,
  });
  final MockAuthService? auth;
  final Resident resident;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final requestAuth = auth ??
        (MockAuthService()..login(resident.phone, MockAuthService.demoPassword));
    final history = CustomerHelpSession.historyOf(context);
    void push(Widget page) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
    void route(String r) => Navigator.pushNamed(context, r);

    return Scaffold(
      backgroundColor: hapCanvas,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            RequestCenter.instance,
            NotificationCenter.instance,
          ]),
          builder: (_, _) => ListView(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ProfileCard(resident: resident),
                      const SizedBox(height: 24),
                      _Section('My activity', [
                        _Row(
                          Icons.assignment_outlined,
                          'My requests',
                          () => push(MyRequestsScreen(auth: requestAuth)),
                          badge: RequestCenter.instance.openCount,
                        ),
                        _Row(
                          Icons.event_available_outlined,
                          'My branch visits',
                          () => route(myAppointmentsFeature.route),
                        ),
                        _Row(
                          Icons.luggage_outlined,
                          'My stays',
                          () => route(myStaysFeature.route),
                        ),
                      ]),
                      _Section('Updates', [
                        _Row(
                          Icons.notifications_outlined,
                          'Notifications',
                          () => push(const NotificationsScreen()),
                          badge: NotificationCenter.instance.unreadCount,
                          badgeColor: hapMelon,
                        ),
                        _Row(
                          Icons.newspaper_outlined,
                          'Project news',
                          () => push(const NewsletterScreen()),
                        ),
                      ]),
                      _Section('Help', [
                        _Row(
                          Icons.call_outlined,
                          'Call customer care',
                          () => launchUrl(
                            Uri(
                              scheme: 'tel',
                              path: SupportContact.hotline.value,
                            ),
                          ),
                          trailingText: SupportContact.hotline.value,
                        ),
                        if (history != null)
                          _Row(
                            Icons.smart_toy_outlined,
                            'AI assistant',
                            () => showDialog<void>(
                              context: context,
                              builder: (_) =>
                                  CustomerAssistant(history: history),
                            ),
                          ),
                        _Row(Icons.help_outline, 'FAQ', () => route('/faq')),
                      ]),
                      _Section('Feedback', [
                        _Row(
                          Icons.chat_bubble_outline,
                          'Feedback & complaints',
                          () => route(feedbackFeature.route),
                        ),
                        _Row(
                          Icons.star_outline_rounded,
                          'Satisfaction survey',
                          () => route(surveyFeature.route),
                        ),
                      ]),
                      HapCard(
                        padding: EdgeInsets.zero,
                        child: _Row(
                          Icons.logout,
                          'Log out',
                          onLogout,
                          danger: true,
                        ).build(context),
                      ),
                    ],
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

class _Section extends StatelessWidget {
  const _Section(this.title, this.rows);
  final String title;
  final List<_Row> rows;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontFamily: hapFont,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
                color: hapWarmGrey,
              ),
            ),
          ),
          HapCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 66, color: hapLine),
                  rows[i].build(context),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row {
  const _Row(
    this.icon,
    this.title,
    this.onTap, {
    this.badge = 0,
    this.badgeColor = hapNavy,
    this.trailingText,
    this.danger = false,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final int badge;
  final Color badgeColor;
  final String? trailingText;
  final bool danger;

  Widget build(BuildContext context) {
    final color = danger ? hapMelon : hapNavy;
    return Semantics(
      button: true,
      label: badge > 0 ? '$title, $badge new' : title,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: danger ? hapMelon.withValues(alpha: .1) : hapWarmTint,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: hapFont,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
              if (trailingText != null)
                Text(
                  trailingText!,
                  style: const TextStyle(
                    fontFamily: hapNumberFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: hapWarmGrey,
                  ),
                ),
              if (badge > 0)
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  height: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$badge',
                    style: const TextStyle(
                      fontFamily: hapNumberFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              if (!danger) ...[
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, color: hapWarmGrey),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.resident});
  final Resident resident;

  @override
  Widget build(BuildContext context) {
    final initials = resident.name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return HapCard(
      color: hapNavy,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          CircleAvatar(
            radius: 27,
            backgroundColor: hapWarmGrey,
            child: Text(
              initials,
              style: const TextStyle(
                fontFamily: hapHeadlineFont,
                fontSize: 19,
                color: hapNavy,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resident.name,
                  style: const TextStyle(
                    fontFamily: hapFont,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  sampleUnit.code,
                  style: const TextStyle(
                    fontFamily: hapFont,
                    fontSize: 13.5,
                    color: hapWarmGrey,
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
