import 'schedule_appointment_screen.dart';

/// Site visits share department availability, cancellation and tracking.
class SiteVisitScreen extends ScheduleAppointmentScreen {
  const SiteVisitScreen({
    super.key,
    required super.resident,
    required super.repository,
    String? initialType,
  }) : super(siteVisit: true, initialService: initialType);
}
