import 'package:material_ui/material_ui.dart';

import '../data/home_sample_data.dart';
import '../data/more_sample_data.dart';
import '../services/request_center.dart';
import '../theme/portal_theme.dart';
import '../widgets/hap_ui.dart';

/// Technical services (CRM): pick a service from the menu and describe it.
class TechnicalServicesScreen extends StatefulWidget {
  const TechnicalServicesScreen({super.key, this.initial});
  final TechnicalService? initial;
  @override
  State<TechnicalServicesScreen> createState() =>
      _TechnicalServicesScreenState();
}

class _TechnicalServicesScreenState extends State<TechnicalServicesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _details = TextEditingController();
  late TechnicalService? _service = widget.initial;
  String _contact = 'Call';
  bool _showServiceError = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _pickService() async {
    final picked = await showModalBottomSheet<TechnicalService>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 0, 8, 12),
                child: Text(
                  'Choose a service',
                  style: TextStyle(
                    fontFamily: hapHeadlineFont,
                    fontSize: 21,
                    color: hapNavy,
                  ),
                ),
              ),
              for (final s in technicalServices)
                ListTile(
                  onTap: () => Navigator.pop(sheet, s),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  selected: s == _service,
                  selectedTileColor: hapWarmTint,
                  leading: HapIconTile(s.icon, size: 42),
                  title: Text(s.name, style: hapLabel),
                  subtitle: Text(
                    s.description,
                    style: hapBody.copyWith(fontSize: 13),
                  ),
                  trailing: s == _service
                      ? const Icon(Icons.check_circle, color: hapNavy)
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) {
      setState(() {
        _service = picked;
        _showServiceError = false;
      });
    }
  }

  void _submit() {
    final okForm = _formKey.currentState!.validate();
    if (_service == null) setState(() => _showServiceError = true);
    if (!okForm || _service == null) return;
    final r = RequestCenter.instance.add(
      kind: RequestKind.technical,
      title: _service!.name,
      details: '${_details.text.trim()}\nPreferred contact: $_contact',
    );
    showHapSuccess(
      context,
      title: 'Request received',
      message:
          'Our ${_service!.team.toLowerCase()} will contact you by ${_contact.toLowerCase()} within 2 working days.',
      reference: r.reference,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _service;
    return HapPage(
      title: 'Technical services',
      subtitle: 'Request help from our technical team for your unit. We’ll follow up and keep you updated in My requests.',
      bottom: HapButton(label: 'Submit request', onPressed: _submit),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HapInfoRow(
                icon: Icons.villa_outlined,
                label: 'Unit',
                value: sampleUnit.code,
              ),
              const SizedBox(height: 18),
              // Service "drop-down" (opens a sheet with all CRM services).
              Semantics(
                button: true,
                label: 'Service type',
                child: InkWell(
                  onTap: _pickService,
                  borderRadius: BorderRadius.circular(16),
                  child: InputDecorator(
                    isEmpty: s == null,
                    decoration:
                        hapField(
                          'Service type',
                          icon: s?.icon ?? Icons.build_outlined,
                        ).copyWith(
                          suffixIcon: const Icon(
                            Icons.expand_more,
                            color: hapNavy,
                          ),
                          errorText: _showServiceError
                              ? 'Choose a service.'
                              : null,
                        ),
                    child: s == null ? null : Text(s.name, style: hapLabel),
                  ),
                ),
              ),
              if (s != null) ...[
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.info_outline,
                        size: 16,
                        color: hapWarmGrey,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${s.description} Handled by the ${s.team}.',
                        style: hapBody.copyWith(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              TextFormField(
                controller: _details,
                minLines: 4,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontFamily: hapFont, color: hapNavy),
                decoration: hapField(
                  'Describe your request',
                  hint: 'Tell us what you need and any details that help…',
                ),
                validator: (v) => (v == null || v.trim().length < 10)
                    ? 'Please add a few more details.'
                    : null,
              ),
              const SizedBox(height: 22),
              const HapSectionTitle('Preferred contact'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (label, icon) in [
                    ('Call', Icons.call_outlined),
                    ('WhatsApp', Icons.chat_outlined),
                    ('Email', Icons.mail_outline),
                  ])
                    HapChoice(
                      label: label,
                      icon: icon,
                      selected: _contact == label,
                      onTap: () => setState(() => _contact = label),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
