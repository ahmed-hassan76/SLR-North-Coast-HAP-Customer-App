class Department {
  const Department(this.id, this.name, [this.fullName]);
  final String id;
  final String name;
  final String? fullName;
  String get description => fullName == null ? name : '$name ($fullName)';
}

abstract final class AppointmentConfig {
  static const tcrmId = 'dept-4';
  static const crmId = 'dept-1';
  static const collectionsId = 'dept-2';
  static const departments = [
    Department(tcrmId, 'TCRM', 'Technical Customer Relationship Management'),
    Department(crmId, 'CRM', 'Customer Relationship Management'),
    Department(collectionsId, 'Collections'),
  ];
  static const office = 'head-office';
  static const site = 'site-visit';
  static const locations = {office: 'Head Office', site: 'Site Visit'};
  static const certificateTypes = [
    'Ownership Certificate',
    'Clearance Certificate',
  ];
  static const catalog = {
    tcrmId: {
      office: {
        'violation': 'Violation Orders',
        'handover': 'Handover Inquiries',
        'core': 'Core Modifications (Post-Handover)',
        'shell': 'Shell Modifications (Post-Handover)',
      },
      site: {'construction': 'Construction Updates', 'snagging': 'Snagging'},
    },
    crmId: {
      office: {
        'ownership': 'Ownership Change',
        'annex': 'New Annex Execution',
        'certificate': 'Certificate Issuance',
        'postpone': 'Postpone Cheques',
        'cheques': 'Handover Cheques',
      },
    },
    collectionsId: {
      office: {'reschedule': 'Reschedule Payment'},
    },
  };
  static const siteClosingHour = 15;
  static const workingDays = {
    DateTime.sunday,
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
  };
  static const openingHour = 10;
  static const closingHour = 16;
  static const slotMinutes = 60;

  static bool isWorkingDay(DateTime date) => workingDays.contains(date.weekday);
  static List<int> minutesFor(String location) => [
    for (
      int minute = openingHour * 60;
      minute + slotMinutes <=
          (location == site ? siteClosingHour : closingHour) * 60;
      minute += slotMinutes
    )
      minute,
  ];
  static String get hours =>
      '${formatTime(openingHour * 60)} to ${formatTime(closingHour * 60)}';
  static String get duration =>
      slotMinutes == 60 ? 'one hour' : '$slotMinutes minutes';

  static String formatTime(int minutes) {
    final hour = minutes ~/ 60;
    final minute = (minutes % 60).toString().padLeft(2, '0');
    return '${hour % 12 == 0 ? 12 : hour % 12}:$minute ${hour < 12 ? 'AM' : 'PM'}';
  }

  static String range(int start, int end) =>
      '${formatTime(start)} – ${formatTime(end)}';
}
