import 'package:material_ui/material_ui.dart';

import '../data/home_sample_data.dart';
import '../data/more_sample_data.dart';
import '../theme/portal_theme.dart';
import '../widgets/hap_ui.dart';

/// Newsletter: project updates for the resident's own project.
class NewsletterScreen extends StatefulWidget {
  const NewsletterScreen({super.key});
  @override
  State<NewsletterScreen> createState() => _NewsletterScreenState();
}

class _NewsletterScreenState extends State<NewsletterScreen> {
  NewsCategory? _filter;
  bool _emailUpdates = true;

  @override
  Widget build(BuildContext context) {
    final issues = sampleNewsletter
        .where((n) => _filter == null || n.category == _filter)
        .toList();
    return HapPage(
      title: 'Project updates',
      children: [
        HapCard(
          color: hapNavy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'YOUR PROJECT',
                style: TextStyle(
                  fontFamily: hapFont,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2.6,
                  color: hapWarmGrey,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                sampleUnit.project,
                style: const TextStyle(
                  fontFamily: hapHeadlineFont,
                  fontSize: 24,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.mail_outline,
                    color: Colors.white70,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Also send updates to my email',
                      style: TextStyle(
                        fontFamily: hapFont,
                        fontSize: 13.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Switch(
                    value: _emailUpdates,
                    onChanged: (v) => setState(() => _emailUpdates = v),
                    thumbColor: WidgetStateProperty.resolveWith(
                      (s) => s.contains(WidgetState.selected) ? hapNavy : null,
                    ),
                    trackColor: WidgetStateProperty.resolveWith(
                      (s) =>
                          s.contains(WidgetState.selected) ? hapWarmGrey : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              HapChoice(
                label: 'All',
                selected: _filter == null,
                onTap: () => setState(() => _filter = null),
              ),
              for (final c in NewsCategory.values) ...[
                const SizedBox(width: 8),
                HapChoice(
                  label: c.label,
                  icon: c.icon,
                  selected: _filter == c,
                  onTap: () => setState(() => _filter = c),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final n in issues) ...[
          HapCard(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => _IssuePage(issue: n)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    HapBadge(n.category.label, color: hapWarmGrey),
                    const Spacer(),
                    Text(
                      n.date,
                      style: const TextStyle(
                        fontFamily: hapNumberFont,
                        fontSize: 12,
                        color: hapInk,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  n.title,
                  style: const TextStyle(
                    fontFamily: hapFont,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: hapNavy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(n.summary, style: hapBody.copyWith(fontSize: 13.5)),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    Text(
                      'Read more',
                      style: TextStyle(
                        fontFamily: hapFont,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: hapNavy,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward, size: 16, color: hapWarmGrey),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _IssuePage extends StatelessWidget {
  const _IssuePage({required this.issue});
  final NewsIssue issue;
  @override
  Widget build(BuildContext context) {
    return HapPage(
      title: 'Project update',
      children: [
        Row(
          children: [
            HapBadge(issue.category.label),
            const SizedBox(width: 10),
            Text(
              issue.date,
              style: const TextStyle(
                fontFamily: hapNumberFont,
                fontSize: 12.5,
                color: hapInk,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          issue.title,
          style: const TextStyle(
            fontFamily: hapHeadlineFont,
            fontSize: 26,
            height: 1.2,
            color: hapNavy,
          ),
        ),
        const SizedBox(height: 16),
        Container(height: 2, width: 40, color: hapWarmGrey),
        const SizedBox(height: 16),
        Text(issue.body, style: hapBody.copyWith(fontSize: 15.5, height: 1.65)),
      ],
    );
  }
}
