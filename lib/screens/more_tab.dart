import 'package:material_ui/material_ui.dart';

import '../config/app_feature_registry.dart';
import '../models/resident.dart';
import '../theme/portal_theme.dart';
import '../widgets/customer_assistant.dart';
import '../widgets/portal_layout.dart';

/// More tab — everything that used to be on the old Home page:
/// feedback, survey, stays, appointments, FAQ, AI Assistant and Logout.
class MoreTab extends StatelessWidget {
  const MoreTab({super.key, required this.resident, required this.onLogout});
  final Resident resident;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final services = [
      (
        guide: feedbackFeature,
        button: 'Open Form',
        icon: Icons.chat_bubble_outline,
        tracking: null,
      ),
      (
        guide: surveyFeature,
        button: 'Start Survey',
        icon: Icons.fact_check_outlined,
        tracking: null,
      ),
      (
        guide: stayFeature,
        button: 'Plan My Stay',
        icon: Icons.calendar_month_outlined,
        tracking: myStaysFeature,
      ),
      (
        guide: appointmentFeature,
        button: 'Book Appointment',
        icon: Icons.event_available_outlined,
        tracking: myAppointmentsFeature,
      ),
    ];
    final history = CustomerHelpSession.historyOf(context);

    return PortalScaffold(
      maxWidth: 960,
      onLogout: onLogout,
      showHelpButtons: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading('More', 'How can we help you today?'),
          const SizedBox(height: 28),
          LayoutBuilder(
            builder: (context, size) {
              final width = size.maxWidth >= 640
                  ? (size.maxWidth - 18) / 2
                  : size.maxWidth;
              return Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [
                  for (final service in services)
                    SizedBox(
                      width: width,
                      child: _ServiceCard(
                        feature: service.guide,
                        icon: service.icon,
                        button: service.button,
                        tracking: service.tracking,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 32),
          Text('Help & Support', style: heading(24)),
          const SizedBox(height: 14),
          Panel(
            padding: EdgeInsets.zero,
            child: Material(
              color: Colors.transparent,
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.help_outline,
                    title: 'FAQ',
                    subtitle: 'Answers to common questions',
                    onTap: () => Navigator.pushNamed(context, '/faq'),
                  ),
                  if (history != null) ...[
                    const Divider(height: 1, color: line),
                    _MenuTile(
                      icon: Icons.smart_toy_outlined,
                      title: 'AI Assistant',
                      subtitle: 'Chat with our virtual assistant',
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => CustomerAssistant(history: history),
                      ),
                    ),
                  ],
                  const Divider(height: 1, color: line),
                  _MenuTile(
                    icon: Icons.logout,
                    title: 'Logout',
                    subtitle: 'Signed in as ${resident.name}',
                    onTap: onLogout,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: mist,
        child: Icon(icon, color: sea),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, color: navy),
      ),
      subtitle: Text(subtitle, style: const TextStyle(color: inkMuted)),
      trailing: const Icon(Icons.chevron_right, color: inkMuted),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.feature,
    required this.icon,
    required this.button,
    this.tracking,
  });
  final AppFeature feature;
  final IconData icon;
  final String button;
  final AppFeature? tracking;

  @override
  Widget build(BuildContext context) {
    void plan() => Navigator.pushNamed(context, feature.route);
    return Panel(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: plan,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: mist,
                  child: Icon(icon, color: sea),
                ),
                const SizedBox(height: 20),
                Text(feature.name, style: heading(25)),
                const SizedBox(height: 10),
                Text(
                  feature.description,
                  style: const TextStyle(color: inkMuted, height: 1.4),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: plan,
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: Text(button),
                    ),
                    if (tracking != null)
                      TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, tracking!.route),
                        child: Text(tracking!.name),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
