import 'package:material_ui/material_ui.dart';

import '../data/more_sample_data.dart';
import '../services/request_center.dart';
import '../theme/portal_theme.dart';
import '../widgets/hap_ui.dart';

/// Lost & found: browse items found in the compound, claim one,
/// or report something you lost.
class LostFoundScreen extends StatelessWidget {
  const LostFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: hapCanvas,
        appBar: AppBar(
          backgroundColor: hapCanvas,
          surfaceTintColor: Colors.transparent,
          foregroundColor: hapNavy,
          titleSpacing: 4,
          title: const Text(
            'Lost & found',
            style: TextStyle(
              fontFamily: hapHeadlineFont,
              fontSize: 21,
              letterSpacing: 1,
              color: hapNavy,
            ),
          ),
          bottom: const TabBar(
            labelColor: hapNavy,
            unselectedLabelColor: hapInk,
            indicatorColor: hapWarmGrey,
            indicatorWeight: 3,
            labelStyle: TextStyle(
              fontFamily: hapFont,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
            unselectedLabelStyle: TextStyle(
              fontFamily: hapFont,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
            tabs: [
              Tab(text: 'Found items'),
              Tab(text: 'Report lost item'),
            ],
          ),
        ),
        body: const TabBarView(children: [_FoundList(), _ReportForm()]),
      ),
    );
  }
}

class _FoundList extends StatefulWidget {
  const _FoundList();
  @override
  State<_FoundList> createState() => _FoundListState();
}

class _FoundListState extends State<_FoundList> {
  String _query = '';
  ItemCategory? _category;
  final Set<String> _claimed = {};

  Future<void> _claim(FoundItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Is this yours?',
          style: TextStyle(fontFamily: hapHeadlineFont, color: hapNavy),
        ),
        content: Text(
          'We’ll hold “${item.name}” for you. Collect it from the $lostFoundDesk and bring your ID to confirm.',
          style: hapBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: hapNavy,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Yes, it’s mine'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final r = RequestCenter.instance.add(
      kind: RequestKind.claim,
      title: 'Claim: ${item.name}',
      details: 'Found at ${item.where} (${item.id})',
    );
    setState(() => _claimed.add(item.id));
    showHapSuccess(
      context,
      title: 'Item reserved for you',
      message: 'Collect it from the $lostFoundDesk.',
      reference: r.reference,
      closePage: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = sampleFoundItems.where((i) {
      final q = _query.toLowerCase();
      return (_category == null || i.category == _category) &&
          (q.isEmpty ||
              i.name.toLowerCase().contains(q) ||
              i.where.toLowerCase().contains(q));
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
      children: [
        TextField(
          onChanged: (v) => setState(() => _query = v),
          style: const TextStyle(fontFamily: hapFont, color: hapNavy),
          decoration: hapField('Search items or places', icon: Icons.search),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              HapChoice(
                label: 'All',
                selected: _category == null,
                onTap: () => setState(() => _category = null),
              ),
              for (final c in ItemCategory.values) ...[
                const SizedBox(width: 8),
                HapChoice(
                  label: c.label,
                  icon: c.icon,
                  selected: _category == c,
                  onTap: () => setState(() => _category = c),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: hapWarmTint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, color: hapWarmGrey),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Collect items from the $lostFoundDesk',
                  style: hapBody.copyWith(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Text(
              'No matching items. Report your lost item and we’ll let you know if it turns up.',
              textAlign: TextAlign.center,
              style: hapBody,
            ),
          ),
        for (final item in items) ...[
          HapCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                HapIconTile(item.category.icon, size: 50),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: hapLabel),
                      const SizedBox(height: 3),
                      Text(
                        item.where,
                        style: hapBody.copyWith(fontSize: 13, height: 1.3),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Found ${item.when} · ${item.id}',
                        style: const TextStyle(
                          fontFamily: hapNumberFont,
                          fontSize: 11.5,
                          color: hapWarmGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _claimed.contains(item.id)
                    ? const HapBadge('Reserved', color: hapNavy)
                    : OutlinedButton(
                        onPressed: () => _claim(item),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: hapNavy,
                          side: const BorderSide(color: hapLine),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: hapFont,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Mine'),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _ReportForm extends StatefulWidget {
  const _ReportForm();
  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  final _formKey = GlobalKey<FormState>();
  final _what = TextEditingController();
  final _where = TextEditingController();
  final _details = TextEditingController();
  ItemCategory _category = ItemCategory.other;
  String _when = 'Today';

  @override
  void dispose() {
    _what.dispose();
    _where.dispose();
    _details.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final r = RequestCenter.instance.add(
      kind: RequestKind.lostItem,
      title: 'Lost: ${_what.text.trim()}',
      details:
          '${_category.label} · ${_where.text.trim()} · $_when${_details.text.trim().isEmpty ? '' : '\n${_details.text.trim()}'}',
    );
    _formKey.currentState!.reset();
    _what.clear();
    _where.clear();
    _details.clear();
    showHapSuccess(
      context,
      title: 'Report received',
      message:
          'Security will check found items and notify you if a match turns up.',
      reference: r.reference,
      closePage: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
        children: [
          const HapSectionTitle('What did you lose?'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in ItemCategory.values)
                HapChoice(
                  label: c.label,
                  icon: c.icon,
                  selected: _category == c,
                  onTap: () => setState(() => _category = c),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _what,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontFamily: hapFont, color: hapNavy),
            decoration: hapField('Item', hint: 'e.g. Silver watch'),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Tell us what you lost.'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _where,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontFamily: hapFont, color: hapNavy),
            decoration: hapField(
              'Where?',
              icon: Icons.place_outlined,
              hint: 'e.g. Main beach, clubhouse…',
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Where do you think you lost it?'
                : null,
          ),
          const SizedBox(height: 20),
          const HapSectionTitle('When?'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final w in const [
                'Today',
                'Yesterday',
                'This week',
                'Earlier',
              ])
                HapChoice(
                  label: w,
                  selected: _when == w,
                  onTap: () => setState(() => _when = w),
                ),
            ],
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _details,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontFamily: hapFont, color: hapNavy),
            decoration: hapField(
              'Description (optional)',
              hint: 'Colour, brand, anything that helps identify it',
            ),
          ),
          const SizedBox(height: 24),
          HapButton(label: 'Submit report', onPressed: _submit),
        ],
      ),
    );
  }
}
