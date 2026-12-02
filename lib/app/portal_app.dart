import 'package:material_ui/material_ui.dart';

import '../config/app_feature_registry.dart';
import '../config/app_services.dart';
import '../models/submissions.dart';
import '../screens/creative_login_screen.dart';
import '../screens/direct_request_screen.dart';
import '../screens/faq_screen.dart';
import '../screens/feedback_screen.dart';
import '../screens/intro_screen.dart';
import '../screens/main_shell.dart';
import '../screens/my_appointments_screen.dart';
import '../screens/my_requests_screen.dart';
import '../screens/my_stays_screen.dart';
import '../screens/plan_stay_screen.dart';
import '../screens/schedule_appointment_screen.dart';
import '../screens/services_tab.dart';
import '../screens/site_visit_screen.dart';
import '../screens/survey_screen.dart';
import '../services/appointment_repository.dart';
import '../services/mock_auth_service.dart';
import '../services/stay_repository.dart';
import '../services/submission_repository.dart';
import '../theme/portal_theme.dart';
import '../widgets/customer_assistant.dart';

class PortalApp extends StatelessWidget {
  const PortalApp({
    super.key,
    required this.auth,
    required this.repository,
    required this.stays,
    required this.appointments,
    this.showIntro = false,
  });
  final MockAuthService auth;
  final SubmissionRepository repository;
  final StayRepository stays;
  final AppointmentRepository appointments;

  /// Plays the Swan Lake intro animation before the login screen.
  final bool showIntro;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final resident = auth.currentResident;
        return MaterialApp(
          // Start a fresh navigation stack when a resident logs in or out.
          key: ValueKey(resident),
          title: 'HAP North Coast',
          theme: portalTheme(),
          builder: (_, navigator) => resident == null
              ? navigator!
              : CustomerHelpSession(child: navigator!),
          debugShowCheckedModeBanner: false,
          home: resident == null
              ? (showIntro
                    ? IntroGate(child: CreativeLoginScreen(auth: auth))
                    : CreativeLoginScreen(auth: auth))
              : MainShell(
                  resident: resident,
                  onLogout: auth.logout,
                  auth: auth,
                ),
          routes: resident == null
              ? {}
              : {
                  '/site-visit': (c) => SiteVisitScreen(
                    resident: resident,
                    repository: appointments,
                    initialType: switch (ModalRoute.of(c)?.settings.arguments) {
                      String id => id,
                      _ => null,
                    },
                  ),
                  '/direct-request': (c) =>
                      switch (ModalRoute.of(c)?.settings.arguments) {
                        AppService.complaint => FeedbackScreen(
                          resident: resident,
                          repository: repository,
                          initialType: SubmissionType.complaint,
                        ),
                        final AppService service => DirectRequestScreen(
                          resident: resident,
                          service: service,
                        ),
                        _ => ServicesTab(auth: auth),
                      },
                  feedbackFeature.route: (c) => FeedbackScreen(
                    initialType:
                        ModalRoute.of(c)?.settings.arguments as SubmissionType?,
                    resident: resident,
                    repository: repository,
                  ),
                  surveyFeature.route: (_) =>
                      SurveyScreen(repository: repository),
                  stayFeature.route: (_) =>
                      PlanStayScreen(resident: resident, repository: stays),
                  myStaysFeature.route: (_) => MyStaysScreen(repository: stays),
                  appointmentFeature.route: (_) => ScheduleAppointmentScreen(
                    resident: resident,
                    repository: appointments,
                  ),
                  myAppointmentsFeature.route: (_) =>
                      MyAppointmentsScreen(repository: appointments),
                  '/my-requests': (_) => MyRequestsScreen(auth: auth),
                  '/faq': (_) => const FaqScreen(),
                },
          onUnknownRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => resident == null
                ? CreativeLoginScreen(auth: auth)
                : MainShell(
                    resident: resident,
                    onLogout: auth.logout,
                    auth: auth,
                  ),
          ),
        );
      },
    );
  }
}
