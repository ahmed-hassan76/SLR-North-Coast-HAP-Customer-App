import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/more_sample_data.dart';

/// Requests the resident submits from the More tab (technical services,
/// site visits, resale, lost & found). Kept in memory for the prototype —
/// replace with the CRM API later.
enum RequestKind { technical, siteVisit, resale, lostItem, claim }

enum RequestStatus { submitted, inProgress, scheduled, closed }

extension RequestStatusX on RequestStatus {
  String get label => switch (this) {
        RequestStatus.submitted => 'Submitted',
        RequestStatus.inProgress => 'In progress',
        RequestStatus.scheduled => 'Scheduled',
        RequestStatus.closed => 'Closed',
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
  });
  final String reference;
  final RequestKind kind;
  final String title;
  final String details;
  final DateTime createdAt;
  RequestStatus status;
  final String? scheduledFor;
}

class RequestCenter extends ChangeNotifier {
  RequestCenter._();
  static final instance = RequestCenter._();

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

  List<ServiceRequest> get items => List.unmodifiable(_items.reversed);
  int get openCount =>
      _items.where((r) => r.status != RequestStatus.closed).length;

  ServiceRequest add({
    required RequestKind kind,
    required String title,
    required String details,
    String? scheduledFor,
  }) {
    final prefix = switch (kind) {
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
