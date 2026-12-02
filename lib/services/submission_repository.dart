import '../config/app_services.dart';
import '../models/resident.dart';
import '../models/submissions.dart';
import 'mock_auth_service.dart';
import 'request_center.dart';

/// Feedback and surveys retain their session history. New complaints also have
/// a durable, resident-specific record in My Requests.
class SubmissionRepository {
  SubmissionRepository(this.auth);

  final MockAuthService auth;
  final _feedback = <FeedbackSubmission>[];
  final _surveys = <SurveySubmission>[];
  int _nextId = 1;

  List<FeedbackSubmission> get feedback => List.unmodifiable(_feedback);
  List<SurveySubmission> get surveys => List.unmodifiable(_surveys);

  Resident get _resident =>
      auth.currentResident ?? (throw StateError('Please log in to submit.'));

  FeedbackSubmission submitFeedback(
    SubmissionType type,
    String message, {
    required FeedbackCategory category,
    String? customCategory,
  }) {
    final resident = _resident;
    final trimmed = message.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Please enter a message.');
    }
    final error = category.validateCustomCategory(customCategory);
    if (error != null) throw ArgumentError(error);
    final submission = FeedbackSubmission(
      'FB-${_nextId++}',
      resident,
      DateTime.now().toUtc(),
      type: type,
      message: trimmed,
      category: category,
      customCategory: category == FeedbackCategory.other
          ? customCategory!.trim()
          : null,
    );
    _feedback.add(submission);
    return submission;
  }

  Future<FeedbackSubmission> submitComplaint(
    String message, {
    required FeedbackCategory category,
    String? customCategory,
    required ComplaintReason reason,
    String? petType,
  }) async {
    final resident = _resident;
    final validation = category.validateCustomCategory(customCategory);
    if (validation != null || message.trim().isEmpty) {
      throw ArgumentError(validation ?? 'Enter your message.');
    }
    if (reason == ComplaintReason.pets &&
        !ComplaintReason.petTypes.contains(petType)) {
      throw ArgumentError('Select a pet concern.');
    }
    final custom = category == FeedbackCategory.other
        ? customCategory!.trim()
        : null;
    final pet = reason == ComplaintReason.pets ? petType : null;
    final request = await RequestCenter.instance.saveDirect(
      resident,
      AppService.complaint,
      action: [reason.label, ?pet].join(' / '),
      details: message,
      complaintFields: {
        'category': category.label,
        'customCategory': ?custom,
        'reason': reason.name,
        'petType': ?pet,
        'followUpRequired': true,
      },
    );
    final record = FeedbackSubmission(
      request.reference,
      resident,
      request.createdAt.toUtc(),
      type: SubmissionType.complaint,
      message: message.trim(),
      category: category,
      customCategory: custom,
      reason: reason,
      petType: pet,
    );
    _feedback.add(record);
    return record;
  }

  SurveySubmission submitSurvey(Map<SurveyQuestion, Rating> answers) {
    final resident = _resident;
    if (!SurveyQuestion.values.every(answers.containsKey)) {
      throw ArgumentError('Please answer every question.');
    }
    final submission = SurveySubmission(
      'SV-${_nextId++}',
      resident,
      DateTime.now().toUtc(),
      answers,
    );
    _surveys.add(submission);
    return submission;
  }
}
