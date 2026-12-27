import 'dart:io';
import '../models/models.dart';
import '../services/api_service.dart';

class HelpdeskRepository {
  final ApiService api;
  HelpdeskRepository(this.api);

  Future<({String token, AppUser user})> login(
      String email, String password) async {
    final res = await api.post('auth/login', body: {
      'email': email.trim(),
      'password': password,
      'device_name': 'Flutter Android',
    });
    final data = res['data'] as Map<String, dynamic>;
    final token = data['token'] as String;
    api.setToken(token);
    return (
      token: token,
      user: AppUser.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<void> logout() async {
    try {
      await api.post('auth/logout');
    } finally {
      api.setToken(null);
    }
  }

  Future<AppUser> fetchMe() async {
    final res = await api.get('auth/me');
    final data = res['data'] as Map<String, dynamic>;
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> fetchDashboard() async {
    final res = await api.get('dashboard');
    return res['data'] as Map<String, dynamic>;
  }

  Future<
      ({
        List<CategoryOption> categories,
        List<DeviceOption> devices,
        List<TechnicianOption> technicians,
      })> fetchMetaOptions() async {
    final res = await api.get('meta/options');
    final data = res['data'] as Map<String, dynamic>;
    return (
      categories: ((data['categories'] as List?) ?? [])
          .map((e) => CategoryOption.fromJson(e as Map<String, dynamic>))
          .toList(),
      devices: ((data['devices'] as List?) ?? [])
          .map((e) => DeviceOption.fromJson(e as Map<String, dynamic>))
          .toList(),
      technicians: ((data['technicians'] as List?) ?? [])
          .map((e) => TechnicianOption.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<List<TicketItem>> fetchTickets({
    String? status,
    String? priority,
    String? query,
    String? scope,
  }) async {
    final q = <String, String>{};
    if (status != null && status.isNotEmpty) q['status'] = status;
    if (priority != null && priority.isNotEmpty) q['priority'] = priority;
    if (query != null && query.isNotEmpty) q['q'] = query;
    if (scope != null && scope.isNotEmpty) q['scope'] = scope;

    final res = await api.get('tickets', query: q);
    final data = res['data'] as Map<String, dynamic>;
    return ((data['tickets'] as List?) ?? [])
        .map((e) => TicketItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TicketItem> fetchTicketDetail(int ticketId) async {
    final res = await api.get('tickets/$ticketId');
    final data = res['data'] as Map<String, dynamic>;
    return TicketItem.fromJson(data['ticket'] as Map<String, dynamic>);
  }

  Future<TicketItem> createTicket({
    required int categoryId,
    int? deviceId,
    required String deviceLabel,
    required String title,
    required String description,
    File? photoFile,
  }) async {
    final res = await api.postMultipart(
      'tickets',
      fields: {
        'category_id': '$categoryId',
        if (deviceId != null) 'device_id': '$deviceId',
        'device_label': deviceLabel,
        'title': title.trim(),
        'description': description.trim(),
      },
      photoFile: photoFile,
    );
    final data = res['data'] as Map<String, dynamic>;
    return TicketItem.fromJson(data['ticket'] as Map<String, dynamic>);
  }

  Future<TicketItem> uploadTicketAttachment({
    required int ticketId,
    required File photoFile,
    required String attachmentType,
  }) async {
    final res = await api.postMultipart(
      'tickets/$ticketId/attachments',
      fields: {'attachment_type': attachmentType},
      photoFile: photoFile,
    );
    final data = res['data'] as Map<String, dynamic>;
    return TicketItem.fromJson(data['ticket'] as Map<String, dynamic>);
  }

  Future<TicketItem> verifyTicket(int ticketId, String priority) async {
    final res = await api
        .post('tickets/$ticketId/verify', body: {'priority': priority});
    final data = res['data'] as Map<String, dynamic>;
    return TicketItem.fromJson(data['ticket'] as Map<String, dynamic>);
  }

  Future<TicketItem> assignTechnician(int ticketId, int technicianId) async {
    final res = await api.post('tickets/$ticketId/assign', body: {
      'technician_id': technicianId,
    });
    final data = res['data'] as Map<String, dynamic>;
    return TicketItem.fromJson(data['ticket'] as Map<String, dynamic>);
  }

  Future<TicketItem> confirmAssignment(int ticketId) async {
    final res = await api.post('tickets/$ticketId/confirm');
    final data = res['data'] as Map<String, dynamic>;
    return TicketItem.fromJson(data['ticket'] as Map<String, dynamic>);
  }

  Future<TicketItem> startHandling(int ticketId) async {
    final res = await api.post('tickets/$ticketId/start');
    final data = res['data'] as Map<String, dynamic>;
    return TicketItem.fromJson(data['ticket'] as Map<String, dynamic>);
  }

  Future<TicketItem> addNote({
    required int ticketId,
    required String note,
    File? photoFile,
  }) async {
    final res = await api.postMultipart(
      'tickets/$ticketId/notes',
      fields: {'note': note.trim()},
      photoFile: photoFile,
    );
    final data = res['data'] as Map<String, dynamic>;
    return TicketItem.fromJson(data['ticket'] as Map<String, dynamic>);
  }

  Future<TicketItem> completeTicket({
    required int ticketId,
    required String summary,
    required String actionTaken,
    File? photoFile,
  }) async {
    final res = await api.postMultipart(
      'tickets/$ticketId/complete',
      fields: {
        'summary': summary.trim(),
        'action_taken': actionTaken.trim(),
      },
      photoFile: photoFile,
    );
    final data = res['data'] as Map<String, dynamic>;
    return TicketItem.fromJson(data['ticket'] as Map<String, dynamic>);
  }

  Future<void> requestTransfer(int ticketId, String reason) async {
    await api
        .post('tickets/$ticketId/transfer', body: {'reason': reason.trim()});
  }

  Future<List<TransferRequestItem>> fetchTransfers(
      {String? status, String? query}) async {
    final q = <String, String>{};
    if (status != null && status.isNotEmpty) q['status'] = status;
    if (query != null && query.isNotEmpty) q['q'] = query;
    final res = await api.get('transfers', query: q);
    final data = res['data'] as Map<String, dynamic>;
    return ((data['transfers'] as List?) ?? [])
        .map((e) => TransferRequestItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> decideTransfer({
    required int transferId,
    required String decision,
    required String adminNote,
    int? replacementTechnicianId,
  }) async {
    await api.post('transfers/$transferId/decide', body: {
      'decision': switch (decision) {
        'approve' => 'Disetujui',
        'reject' => 'Ditolak',
        _ => decision
      },
      'admin_note': adminNote.trim(),
      if (replacementTechnicianId != null)
        'replacement_technician_id': replacementTechnicianId,
    });
  }

  Future<List<AppNotificationItem>> fetchNotifications() async {
    final res = await api.get('notifications');
    final data = res['data'] as Map<String, dynamic>;
    return ((data['notifications'] as List?) ?? [])
        .map((e) => AppNotificationItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> markNotificationRead(int id) =>
      api.post('notifications/$id/read');
  Future<void> markAllNotificationsRead() => api.post('notifications/read-all');

  Future<Map<String, bool>> fetchNotificationSettings() async {
    final res = await api.get('notification-settings');
    final d = res['data'] as Map<String, dynamic>;
    return {
      'push_enabled': d['push_enabled'] == true,
      'status_updates': d['status_updates'] == true,
      'assignment_alerts': d['assignment_alerts'] == true,
      'reassignment_alerts': d['reassignment_alerts'] == true,
      'sound_enabled': d['sound_enabled'] == true,
    };
  }

  Future<void> updateNotificationSettings(Map<String, bool> settings) =>
      api.put('notification-settings', body: settings);

  Future<AppUser> updateProfile({
    required String name,
    required String department,
    required String phone,
    String? specialization,
  }) async {
    final res = await api.put('profile', body: {
      'name': name.trim(),
      'department': department.trim(),
      'phone': phone.trim(),
      if (specialization != null) 'specialization': specialization.trim(),
    });
    final data = res['data'] as Map<String, dynamic>;
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<AppUser> uploadAvatar(File photoFile) async {
    final res = await api.postMultipart('profile/avatar', photoFile: photoFile);
    final data = res['data'] as Map<String, dynamic>;
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<AppUser> deleteAvatar() async {
    final res = await api.delete('profile/avatar');
    final data = res['data'] as Map<String, dynamic>;
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<void> updatePassword(
      String currentPassword, String newPassword) async {
    await api.put('profile/password', body: {
      'current_password': currentPassword,
      'new_password': newPassword,
    });
  }
}
