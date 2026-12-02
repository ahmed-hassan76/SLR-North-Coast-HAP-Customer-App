import 'package:material_ui/material_ui.dart';

import '../config/app_services.dart';
import '../models/resident.dart';
import '../services/request_center.dart';
import '../widgets/hap_ui.dart';
import '../widgets/resident_information.dart';

class DirectRequestScreen extends StatefulWidget {
  const DirectRequestScreen({
    super.key,
    required this.resident,
    required this.service,
  });
  final Resident resident;
  final AppService service;
  @override
  State<DirectRequestScreen> createState() => _DirectRequestScreenState();
}

class _DirectRequestScreenState extends State<DirectRequestScreen> {
  final _form = GlobalKey<FormState>();
  final _details = TextEditingController();
  String? _action, _error;
  bool _saving = false;
  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final request = await RequestCenter.instance.saveDirect(
        widget.resident,
        widget.service,
        action: _action,
        details: _details.text,
      );
      if (!mounted) return;
      await showHapSuccess(
        context,
        title: 'Request Submitted!',
        message: 'Your request has been submitted successfully.',
        reference: request.reference,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Your request could not be saved. Please try again.';
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => HapPage(
    title: widget.service.label,
    bottom: HapButton(
      label: _saving ? 'Saving…' : 'Submit Request',
      onPressed: _saving ? null : _submit,
    ),
    children: [
      ResidentInformation(widget.resident, title: 'Customer Information'),
      const SizedBox(height: 16),
      Form(
        key: _form,
        child: Column(
          children: [
            if (widget.service.actions.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: hapField('Action'),
                items: [
                  for (final a in widget.service.actions)
                    DropdownMenuItem(value: a, child: Text(a)),
                ],
                onChanged: _saving ? null : (a) => _action = a,
                validator: (a) => a == null ? 'Select an action.' : null,
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _details,
              maxLines: 4,
              decoration: hapField('Additional details (optional)'),
            ),
            if (_error != null) Text(_error!),
          ],
        ),
      ),
    ],
  );
}
