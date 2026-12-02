enum AppService {
  qr('qr', 'Request QR Code'),
  complaint('complaint', 'File a Complaint'),
  permit('work-permit', 'Work Permit', [
    'Issue Work Permit',
    'Renew Work Permit',
  ]),
  consumption('consumption', 'Consumption Fee', ['Payment', 'Retrieval']),
  family('add-family', 'Add Family Member to Unit'),
  housekeeping('housekeeping', 'Housekeeping'),
  landscaping('landscaping', 'Landscaping'),
  maintenance('house-maintenance', 'House Maintenance'),
  publicMaintenance('public-maintenance', 'Public Area Maintenance');

  const AppService(this.id, this.label, [this.actions = const []]);
  final String id;
  final String label;
  final List<String> actions;
}
