import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/home_sample_data.dart';
import '../services/request_center.dart';
import '../theme/portal_theme.dart';
import '../widgets/hap_ui.dart';

/// Resale my unit: register interest and our resale team calls back.
class ResaleScreen extends StatefulWidget {
  const ResaleScreen({super.key});
  @override
  State<ResaleScreen> createState() => _ResaleScreenState();
}

class _ResaleScreenState extends State<ResaleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _price = TextEditingController();
  final _notes = TextEditingController();
  String _timing = 'Within 3 months';
  String _contact = 'Call';
  bool _consent = false;
  bool _showConsentError = false;

  @override
  void dispose() {
    _price.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_consent) {
      setState(() => _showConsentError = true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final price = _price.text.trim();
    final r = RequestCenter.instance.add(
      kind: RequestKind.resale,
      title: 'Resale – ${sampleUnit.code}',
      details: [
        'Timing: $_timing',
        if (price.isNotEmpty) 'Expected price: EGP $price',
        'Contact: $_contact',
        if (_notes.text.trim().isNotEmpty) _notes.text.trim(),
      ].join('\n'),
    );
    showHapSuccess(
      context,
      title: 'We’ll be in touch',
      message: 'A resale advisor will contact you within 3 working days to discuss a valuation and next steps.',
      reference: r.reference,
    );
  }

  @override
  Widget build(BuildContext context) {
    return HapPage(
      title: 'Resale my unit',
      bottom: HapButton(label: 'Request a callback', onPressed: _submit),
      children: [
        HapCard(
          color: hapNavy,
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.sell_outlined,
                  color: hapWarmGrey,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  'Thinking of selling? Our resale team will value your unit, market it and handle the paperwork with you.',
                  style: TextStyle(
                    fontFamily: hapFont,
                    fontSize: 14,
                    height: 1.45,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HapInfoRow(
                icon: Icons.villa_outlined,
                label: 'Unit',
                value: '${sampleUnit.code} · ${sampleUnit.area}',
              ),
              const SizedBox(height: 22),
              const HapSectionTitle('When would you like to sell?'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final t in const [
                    'As soon as possible',
                    'Within 3 months',
                    'Just exploring',
                  ])
                    HapChoice(
                      label: t,
                      selected: _timing == t,
                      onTap: () => setState(() => _timing = t),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  fontFamily: hapNumberFont,
                  color: hapNavy,
                  fontSize: 16,
                ),
                decoration: hapField(
                  'Expected price in EGP (optional)',
                  icon: Icons.payments_outlined,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notes,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontFamily: hapFont, color: hapNavy),
                decoration: hapField(
                  'Anything we should know? (optional)',
                  hint: 'e.g. furnished, rented, preferred viewing times…',
                ),
              ),
              const SizedBox(height: 22),
              const HapSectionTitle('Preferred contact'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (label, icon) in const [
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
              const SizedBox(height: 18),
              CheckboxListTile(
                value: _consent,
                onChanged: (v) => setState(() {
                  _consent = v ?? false;
                  if (_consent) _showConsentError = false;
                }),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: hapNavy,
                title: Text(
                  'I agree to be contacted by the Hassan Allam Properties resale team about selling my unit.',
                  style: hapBody.copyWith(fontSize: 13.5),
                ),
                subtitle: _showConsentError
                    ? Text(
                        'Please tick this box to continue.',
                        style: TextStyle(
                          fontFamily: hapFont,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
