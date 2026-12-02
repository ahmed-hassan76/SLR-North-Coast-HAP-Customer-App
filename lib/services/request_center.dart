import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../config/app_services.dart';
import '../data/more_sample_data.dart';
import '../models/resident.dart';
import 'local_records_android.dart'
    if (dart.library.js_interop) 'local_records_web.dart'
    as storage;

/// Direct services use resident-scoped storage. Other request types preserve
/// the portal's existing in-session tracking.
enum RequestKind { technical, siteVisit, resale, lostItem, claim, direct }

enum RequestStatus {
  submitted,
  inProgress,
  scheduled,
  closed,
  pendingFollowUp,
  cancelled,
}

extension RequestStatusX on RequestStatus {
  String get label => switch (this) {
    RequestStatus.pendingFollowUp => 'Pending Follow-up',
    RequestStatus.submitted => 'Submitted',
    RequestStatus.inProgress => 'In progress',
    RequestStatus.scheduled => 'Scheduled',
    RequestStatus.closed => 'Closed',
    RequestStatus.cancelled => 'Cancelled',
  };
}

class ServiceRequest {
  ServiceRequest({
    required this.reference,
    required this.kind,
    required this.title,
    required this.details,
    required this.createdAt,
    required this.status,
    this.scheduledFor,
    this.action,
    this.residentId,
    this.id,
    this.cancelledAt,
  });
  final String reference;
  final RequestKind kind;
  final String title;
  final String details;
  final DateTime createdAt;
  RequestStatus status;
  final String? scheduledFor, action, residentId;
  final String? id;
  final DateTime? cancelledAt;
}

class RequestCenter extends ChangeNotifier {
  RequestCenter();
  static final instance = RequestCenter();

  final _random = math.Random();
  final List<ServiceRequest> _items = [
    ServiceRequest(
      reference: 'TS-24790',
      kind: RequestKind.technical,
      title: 'Handover inquiries',
      details: 'When will I receive the handover documents?',
      createdAt: DateTime(2026, 11, 22),
      status: RequestStatus.inProgress,
    ),
  ];

  final _direct = <String, ServiceRequest>{};
  String? _residentId;
  String? loadError;
  List<ServiceRequest> get items =>
      [..._items, ..._direct.values.where((r) => r.residentId == _residentId)]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  int get openCount =>
      items.where((r) => r.status != RequestStatus.closed).length;

  String _prefix(String id) => 'hap.direct.v1/${Uri.encodeComponent(id)}/';
  String _newReference() =>
      'APP-${List.generate(8, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';

  ServiceRequest _request(Map<String, dynamic> m) => ServiceRequest(
    reference: m['reference'] as String,
    kind: RequestKind.direct,
    title: m['serviceName'] as String,
    details: m['details'] as String,
    createdAt: DateTime.parse(m['submittedAt'] as String).toLocal(),
    status: m['cancelledAt'] != null
        ? RequestStatus.cancelled
        : m['followUpRequired'] == true
        ? RequestStatus.pendingFollowUp
        : RequestStatus.submitted,
    action: m['action'] as String?,
    residentId: m['residentId'] as String,
    id: m['reference'] as String,
    cancelledAt: m['cancelledAt'] == null
        ? null
        : DateTime.parse(m['cancelledAt'] as String),
  );

  Future<void> loadFor(String id) async {
    _residentId = id;
    _direct.clear();
    loadError = null;
    try {
      final records = await storage.readRecords(_prefix(id));
      if (_residentId != id) return;
      for (final raw in records) {
        final r = _request(jsonDecode(raw) as Map<String, dynamic>);
        _direct[r.reference] = r;
      }
    } catch (_) {
      if (_residentId == id) {
        loadError = 'Saved app requests could not be loaded.';
      }
    }
    notifyListeners();
  }

  Future<ServiceRequest> saveDirect(
    Resident resident,
    AppService service, {
    String? action,
    String details = '',
    Map<String, Object> complaintFields = const {},
  }) async {
    if (service.actions.isNotEmpty && !service.actions.contains(action)) {
      throw StateError('Select a service action.');
    }
    if (service.actions.isEmpty &&
        service != AppService.complaint &&
        action != null) {
      throw StateError('This service does not have a selectable action.');
    }
    final id = _newReference();
    final record = <String, Object?>{
      ...complaintFields,
      'reference': id,
      'residentId': resident.id,
      'customerName': resident.name,
      'phone': resident.phone,
      'serviceId': service.id,
      'serviceName': service.label,
      'action': action,
      'details': details.trim(),
      'submittedAt': DateTime.now().toUtc().toIso8601String(),
    };
    if (!await storage.compareAndSetRecord(
      '${_prefix(resident.id)}$id',
      null,
      jsonEncode(record),
    )) {
      throw StateError('Please submit your request again.');
    }
    final result = _request(record);
    if (_residentId == resident.id) _direct[id] = result;
    notifyListeners();
    return result;
  }

  Future<void> cancelRequest(String id) async {
    final residentId = _residentId;
    if (residentId == null) throw StateError('Please sign in again.');
    final key = '${_prefix(residentId)}$id';
    final raw = await storage.readRecord(key);
    if (raw == null) throw StateError('This request could not be found.');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final status =
        data['status'] ??
        (data['followUpRequired'] == true ? 'pendingFollowUp' : 'submitted');
    if (data['residentId'] != residentId ||
        data['cancelledAt'] != null ||
        !const ['submitted', 'pending', 'pendingFollowUp'].contains(status))
      throw StateError('This request is no longer eligible for cancellation.');
    data['cancelledAt'] = DateTime.now().toUtc().toIso8601String();
    if (!await storage.compareAndSetRecord(key, raw, jsonEncode(data)))
      throw StateError('This request changed. Please try again.');
    await loadFor(residentId);
  }

  ServiceRequest add({
    required RequestKind kind,
    required String title,
    required String details,
    String? scheduledFor,
  }) {
    final prefix = switch (kind) {
      RequestKind.direct => throw StateError(
        'Use saveDirect for app services.',
      ),
      RequestKind.technical => 'TS',
      RequestKind.siteVisit => 'SV',
      RequestKind.resale => 'RS',
      RequestKind.lostItem => 'LF',
      RequestKind.claim => 'LF',
    };
    final request = ServiceRequest(
      reference: '$prefix-${24800 + _random.nextInt(900)}',
      kind: kind,
      title: title,
      details: details,
      createdAt: DateTime.now(),
      status: scheduledFor != null
          ? RequestStatus.scheduled
          : RequestStatus.submitted,
      scheduledFor: scheduledFor,
    );
    _items.add(request);
    notifyListeners();
    return request;
  }
}

/// In-app notifications (installment due, legal warning, unit ready for
/// site visits, newsletter, request updates). Push delivery needs a backend
/// (e.g. Firebase Cloud Messaging) — this keeps the inbox and unread count.
class NotificationCenter extends ChangeNotifier {
  NotificationCenter._();
  static final instance = NotificationCenter._();

  final List<AppNotice> notices = sampleNotices;
  final Set<String> _read = {'nt-3', 'nt-2'};

  bool isRead(AppNotice n) => _read.contains(n.id);
  int get unreadCount => notices.where((n) => !isRead(n)).length;

  void markRead(AppNotice n) {
    if (_read.add(n.id)) notifyListeners();
  }

  void markAllRead() {
    _read.addAll(notices.map((n) => n.id));
    notifyListeners();
  }
}
