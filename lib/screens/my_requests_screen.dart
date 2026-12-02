import 'package:material_ui/material_ui.dart';

import '../models/appointment.dart';
import '../models/stay_request.dart';
import '../services/appointment_repository.dart';
import '../services/mock_auth_service.dart';
import '../services/request_center.dart';
import '../services/stay_repository.dart';
import '../widgets/booking_cancellation.dart';
import '../widgets/hap_ui.dart';
import 'plan_stay_screen.dart';
import 'schedule_appointment_screen.dart';

class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({super.key, this.auth});
  final MockAuthService? auth;
  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen>
    with SingleTickerProviderStateMixin {
  late final tabs = TabController(length: 3, vsync: this);
  MockAuthService get auth => widget.auth ?? MockAuthService.instance;
  late final appointmentsRepo = AppointmentRepository(auth);
  late final staysRepo = StayRepository(auth);
  late Future<List<Appointment>> appointments = appointmentsRepo
      .myAppointments();
  late Future<List<StayRequest>> stays = staysRepo.myStays();
  bool busy = false;

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  void refresh() => setState(() {
    appointments = appointmentsRepo.myAppointments();
    stays = staysRepo.myStays();
  });
  void toast(String text) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> cancelAppointment(Appointment item) async {
    final yes = await confirmBookingCancellation(
      context,
      title: 'Cancel Appointment?',
      message: 'Are you sure you want to cancel this appointment?',
      keepLabel: 'Keep Appointment',
      confirmLabel: 'Yes, Cancel Appointment',
    );
    if (yes != true || !mounted) return;
    try {
      await appointmentsRepo.cancel(item);
      refresh();
      toast('Your appointment has been cancelled successfully.');
    } catch (e) {
      toast(
        e is StateError ? e.message : 'Your cancellation could not be saved.',
      );
    }
  }

  Future<void> cancelStay(StayRequest item) async {
    final yes = await confirmBookingCancellation(
      context,
      title: 'Cancel Your Stay?',
      message: 'Are you sure you want to cancel this scheduled stay?',
      keepLabel: 'Keep My Stay',
      confirmLabel: 'Yes, Cancel Stay',
    );
    if (yes != true || !mounted) return;
    try {
      await staysRepo.cancel(item.id);
      refresh();
      toast('Your stay has been cancelled successfully.');
    } catch (e) {
      toast(
        e is StateError ? e.message : 'Your cancellation could not be saved.',
      );
    }
  }

  Future<void> cancelService(ServiceRequest item) async {
    final yes = await confirmBookingCancellation(
      context,
      title: 'Cancel Request?',
      message: 'Are you sure you want to cancel this request?',
      keepLabel: 'Keep Request',
      confirmLabel: 'Yes, Cancel Request',
    );
    if (yes != true || !mounted) return;
    try {
      await RequestCenter.instance.cancelRequest(item.reference);
      toast('Your request has been cancelled successfully.');
    } catch (e) {
      toast(
        e is StateError ? e.message : 'Your cancellation could not be saved.',
      );
    }
  }

  Widget appointmentList() => FutureBuilder<List<Appointment>>(
    future: appointments,
    builder: (context, s) {
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final now = appointmentsRepo.clock();
      if (s.data!.isEmpty)
        return const Center(child: Text('No appointments yet.'));
      return ListView(
        children: [
          for (final a in s.data!)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Appointment ID: ${a.id}'),
                    Text(
                      '${a.department.name} / ${a.locationName ?? 'Head Office'}',
                    ),
                    Text('Service: ${a.serviceName ?? 'Appointment'}'),
                    if (a.certificateType != null)
                      Text('Certificate Type: ${a.certificateType}'),
                    Text(
                      MaterialLocalizations.of(context).formatShortDate(a.date),
                    ),
                    Text(a.timeSlot),
                    BookingStatusBadge(a.statusOn(now)),
                    Wrap(
                      children: [
                        if (a.canRescheduleOn(now))
                          TextButton(
                            onPressed: () async {
                              final ok = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ScheduleAppointmentScreen(
                                    resident: a.resident,
                                    repository: appointmentsRepo,
                                    editingAppointment: a,
                                  ),
                                ),
                              );
                              if (ok == true && mounted) refresh();
                            },
                            child: const Text('Reschedule'),
                          ),
                        if (a.canCancelOn(now))
                          TextButton(
                            onPressed: busy ? null : () => cancelAppointment(a),
                            child: const Text('Cancel Appointment'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
  Widget stayList() => FutureBuilder<List<StayRequest>>(
    future: stays,
    builder: (context, s) {
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final now = staysRepo.clock();
      if (s.data!.isEmpty) return const Center(child: Text('No stays yet.'));
      return ListView(
        children: [
          for (final a in s.data!)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Request ID: ${a.id}'),
                    Text('Parcel ${a.parcel}'),
                    Text(
                      'Arrival: ${MaterialLocalizations.of(context).formatShortDate(a.arrival)}',
                    ),
                    Text(
                      'Departure: ${MaterialLocalizations.of(context).formatShortDate(a.departure)}',
                    ),
                    Text('Stay Duration: ${a.nights} nights'),
                    BookingStatusBadge(a.statusOn(now)),
                    Wrap(
                      children: [
                        if (a.canRescheduleOn(now))
                          TextButton(
                            onPressed: () async {
                              final ok = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlanStayScreen(
                                    resident: a.resident,
                                    repository: staysRepo,
                                    editingStay: a,
                                  ),
                                ),
                              );
                              if (ok == true && mounted) refresh();
                            },
                            child: const Text('Reschedule'),
                          ),
                        if (a.canCancelOn(now))
                          TextButton(
                            onPressed: busy ? null : () => cancelStay(a),
                            child: const Text('Cancel Stay'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
  Widget serviceList() {
    final residentId = auth.currentResident?.id;
    final items = RequestCenter.instance.items
        .where((r) => r.residentId == residentId)
        .toList();
    if (items.isEmpty)
      return const Center(child: Text('No service requests yet.'));
    return ListView(
      children: [
        for (final a in items)
          Card(
            child: ListTile(
              title: Text(a.title),
              subtitle: Text('${a.reference} / ${a.action ?? a.status.label}'),
              trailing:
                  a.kind == RequestKind.direct &&
                      (a.status == RequestStatus.submitted ||
                          a.status == RequestStatus.pendingFollowUp)
                  ? TextButton(
                      onPressed: busy ? null : () => cancelService(a),
                      child: const Text('Cancel Request'),
                    )
                  : Text(a.status.label),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: RequestCenter.instance,
    builder: (context, _) => HapPage(
      title: 'My requests',
      subtitle: 'View and manage appointments, stays and services.',
      children: [
        TabBar(
          controller: tabs,
          tabs: const [
            Tab(text: 'Appointments'),
            Tab(text: 'Stays'),
            Tab(text: 'Services'),
          ],
        ),
        SizedBox(
          height: 560,
          child: TabBarView(
            controller: tabs,
            children: [appointmentList(), stayList(), serviceList()],
          ),
        ),
      ],
    ),
  );
}
