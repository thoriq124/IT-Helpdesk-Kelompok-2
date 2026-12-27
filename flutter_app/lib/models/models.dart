class AppUser {
  final int id;
  final String employeeId;
  final String name;
  final String email;
  final String role; // 'karyawan' | 'teknisi' | 'admin'
  final String roleName;
  final String department;
  final String phone;
  final String? specialization;
  final String? avatarUrl;
  final String initials;

  const AppUser({
    required this.id,
    required this.employeeId,
    required this.name,
    required this.email,
    required this.role,
    required this.roleName,
    required this.department,
    required this.phone,
    this.specialization,
    this.avatarUrl,
    required this.initials,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: (j['id'] as num).toInt(),
    employeeId: (j['employee_id'] ?? '') as String,
    name: (j['name'] ?? '') as String,
    email: (j['email'] ?? '') as String,
    role: (j['role'] ?? 'karyawan') as String,
    roleName: (j['role_name'] ?? 'Karyawan') as String,
    department: (j['department'] ?? '') as String,
    phone: (j['phone'] ?? '') as String,
    specialization: j['specialization'] as String?,
    avatarUrl: j['avatar_url'] as String?,
    initials: (j['initials'] ?? 'IT') as String,
  );
}

class TicketHistoryItem {
  final int id;
  final String title;
  final String description;
  final String actor;
  final String timestamp;
  final String? photoUrl;
  final String? photoName;
  final String? photoSize;

  const TicketHistoryItem({
    required this.id,
    required this.title,
    required this.description,
    required this.actor,
    required this.timestamp,
    this.photoUrl,
    this.photoName,
    this.photoSize,
  });

  factory TicketHistoryItem.fromJson(Map<String, dynamic> j) =>
      TicketHistoryItem(
        id: (j['id'] as num).toInt(),
        title: (j['title'] ?? '') as String,
        description: (j['description'] ?? '') as String,
        actor: (j['actor'] ?? '') as String,
        timestamp: (j['timestamp'] ?? '') as String,
        photoUrl: j['photo_url'] as String?,
        photoName: j['photo_name'] as String?,
        photoSize: j['photo_size'] as String?,
      );
}

class TicketResolution {
  final String summary;
  final String actionTaken;
  final String technicianName;
  final String completedAt;
  final String? proofPhotoUrl;
  final String? proofPhotoName;

  const TicketResolution({
    required this.summary,
    required this.actionTaken,
    required this.technicianName,
    required this.completedAt,
    this.proofPhotoUrl,
    this.proofPhotoName,
  });

  factory TicketResolution.fromJson(Map<String, dynamic> j) => TicketResolution(
    summary: (j['summary'] ?? '') as String,
    actionTaken: (j['action_taken'] ?? '') as String,
    technicianName: (j['technician_name'] ?? '') as String,
    completedAt: (j['completed_at'] ?? '') as String,
    proofPhotoUrl: j['proof_photo_url'] as String?,
    proofPhotoName: j['proof_photo_name'] as String?,
  );
}

class TicketItem {
  final int id;
  final String ticketNumber;
  final String title;
  final int categoryId;
  final String category;
  final String categoryIcon;
  final String device;
  final String description;
  final String status; // 'Menunggu' | 'Diproses' | 'Selesai'
  bool get awaitingApproval =>
      status == 'Diproses' && assignmentState == 'completed';
  String get displayStatus =>
      awaitingApproval ? 'Perlu persetujuan' : ticketLabel(status);
  final String assignmentState;
  final String? historyStatus;
  bool get isNewTask =>
      status != 'Selesai' &&
      const {'assigned_pending', 'assigned'}.contains(assignmentState);
  bool get inProgress =>
      status != 'Selesai' &&
      const {
        'confirmed',
        'in_progress',
        'reassignment_requested',
        'completed',
      }.contains(assignmentState);
  String get taskLabel => status == 'Selesai'
      ? 'Selesai'
      : isNewTask
      ? 'Tugas Baru'
      : inProgress
      ? 'Diproses'
      : status;
  bool matchesSearch(String query) {
    final q = query.trim().toLowerCase();
    return [
      ticketNumber,
      title,
      reporterName,
    ].any((field) => field.toLowerCase().contains(q));
  }

  final String priority;
  final bool isVerified;
  final int reporterId;
  final String reporterName;
  final String reporterDivision;
  final int? technicianId;
  final String? technicianName;
  final String? technicianSpec;
  final String? photoUrl;
  final String? photoName;
  final String? photoSize;
  final String? devicePhotoUrl;
  final String createdAt;
  final String shortDate;
  final List<TicketHistoryItem> timeline;
  final List<TicketHistoryItem> notes;
  final TicketResolution? resolution;

  const TicketItem({
    required this.id,
    required this.ticketNumber,
    required this.title,
    required this.categoryId,
    required this.category,
    required this.categoryIcon,
    required this.device,
    required this.description,
    required this.status,
    required this.assignmentState,
    this.historyStatus,
    required this.priority,
    required this.isVerified,
    required this.reporterId,
    required this.reporterName,
    required this.reporterDivision,
    this.technicianId,
    this.technicianName,
    this.technicianSpec,
    this.photoUrl,
    this.photoName,
    this.photoSize,
    this.devicePhotoUrl,
    required this.createdAt,
    required this.shortDate,
    this.timeline = const [],
    this.notes = const [],
    this.resolution,
  });

  factory TicketItem.fromJson(Map<String, dynamic> j) => TicketItem(
    id: (j['id'] as num).toInt(),
    ticketNumber: (j['ticket_number'] ?? '') as String,
    title: (j['title'] ?? '') as String,
    categoryId: (j['category_id'] as num?)?.toInt() ?? 1,
    category: (j['category'] ?? '') as String,
    categoryIcon: (j['category_icon'] ?? 'laptop') as String,
    device: (j['device'] ?? '') as String,
    description: (j['description'] ?? '') as String,
    status: (j['status'] ?? 'Menunggu') as String,
    historyStatus: j['history_status'] as String?,
    assignmentState: (j['assignment_state'] ?? 'unassigned') as String,
    priority: (j['priority'] ?? 'Sedang') as String,
    isVerified: j['is_verified'] == true || j['is_verified'] == 1,
    reporterId: (j['reporter_id'] as num?)?.toInt() ?? 0,
    reporterName: (j['reporter_name'] ?? '') as String,
    reporterDivision: (j['reporter_division'] ?? '') as String,
    technicianId: (j['technician_id'] as num?)?.toInt(),
    technicianName: j['technician_name'] as String?,
    technicianSpec: j['technician_spec'] as String?,
    photoUrl: j['photo_url'] as String?,
    photoName: j['photo_name'] as String?,
    photoSize: j['photo_size'] as String?,
    devicePhotoUrl: j['device_photo_url'] as String?,
    createdAt: (j['created_at'] ?? '') as String,
    shortDate: (j['short_date'] ?? '') as String,
    timeline: ((j['timeline'] as List?) ?? [])
        .map((e) => TicketHistoryItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    notes: ((j['notes'] as List?) ?? [])
        .map((e) => TicketHistoryItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    resolution: j['resolution'] != null
        ? TicketResolution.fromJson(j['resolution'] as Map<String, dynamic>)
        : null,
  );
}

class TransferRequestItem {
  final int id;
  final int ticketId;
  final String ticketNumber;
  final String ticketTitle;
  final String category;
  final int fromTechnicianId;
  final String fromTechnicianName;
  final String fromTechnicianSpec;
  final String? toTechnicianName;
  final String reason;
  final String status;
  final String? adminNote;
  final String shortDate;
  final String requestedAt;

  const TransferRequestItem({
    required this.id,
    required this.ticketId,
    required this.ticketNumber,
    required this.ticketTitle,
    required this.category,
    required this.fromTechnicianId,
    required this.fromTechnicianName,
    required this.fromTechnicianSpec,
    this.toTechnicianName,
    required this.reason,
    required this.status,
    this.adminNote,
    required this.shortDate,
    required this.requestedAt,
  });

  factory TransferRequestItem.fromJson(Map<String, dynamic> j) =>
      TransferRequestItem(
        id: (j['id'] as num).toInt(),
        ticketId: (j['ticket_id'] as num).toInt(),
        ticketNumber: (j['ticket_number'] ?? '') as String,
        ticketTitle: (j['ticket_title'] ?? '') as String,
        category: (j['category'] ?? '') as String,
        fromTechnicianId: (j['from_technician_id'] as num).toInt(),
        fromTechnicianName: (j['from_technician_name'] ?? '') as String,
        fromTechnicianSpec: (j['from_technician_spec'] ?? '') as String,
        toTechnicianName: j['to_technician_name'] as String?,
        reason: (j['reason'] ?? '') as String,
        status: (j['status'] ?? 'Menunggu') as String,
        adminNote: j['admin_note'] as String?,
        shortDate: (j['short_date'] ?? '') as String,
        requestedAt: (j['requested_at'] ?? '') as String,
      );
}

class AppNotificationItem {
  final int id;
  final String title;
  final String body;
  final String type;
  final int? ticketId;
  final int? transferId;
  final bool isRead;
  final String timestamp;

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.ticketId,
    this.transferId,
    required this.isRead,
    required this.timestamp,
  });

  factory AppNotificationItem.fromJson(Map<String, dynamic> j) =>
      AppNotificationItem(
        id: (j['id'] as num).toInt(),
        title: (j['title'] ?? '') as String,
        body: (j['body'] ?? '') as String,
        type: (j['type'] ?? 'ticket') as String,
        ticketId: (j['ticket_id'] as num?)?.toInt(),
        transferId: (j['transfer_id'] as num?)?.toInt(),
        isRead: j['is_read'] == true || j['is_read'] == 1,
        timestamp: (j['timestamp'] ?? '') as String,
      );
}

class CategoryOption {
  final int id;
  final String name;
  final String iconKey;
  const CategoryOption({
    required this.id,
    required this.name,
    required this.iconKey,
  });

  factory CategoryOption.fromJson(Map<String, dynamic> j) => CategoryOption(
    id: (j['id'] as num).toInt(),
    name: (j['name'] ?? '') as String,
    iconKey: (j['icon_key'] ?? 'laptop') as String,
  );
}

class DeviceOption {
  final int id;
  final int categoryId;
  final String name;
  const DeviceOption({
    required this.id,
    required this.categoryId,
    required this.name,
  });

  factory DeviceOption.fromJson(Map<String, dynamic> j) => DeviceOption(
    id: (j['id'] as num).toInt(),
    categoryId: (j['category_id'] as num).toInt(),
    name: (j['name'] ?? '') as String,
  );
}

class TechnicianOption {
  final int id;
  final String name;
  final String specialization;
  final int activeTasks;
  const TechnicianOption({
    required this.id,
    required this.name,
    required this.specialization,
    required this.activeTasks,
  });

  factory TechnicianOption.fromJson(Map<String, dynamic> j) => TechnicianOption(
    id: (j['id'] as num).toInt(),
    name: (j['name'] ?? '') as String,
    specialization: (j['specialization'] ?? 'IT Support') as String,
    activeTasks: (j['active_tasks'] as num?)?.toInt() ?? 0,
  );
}

String ticketLabel(String s) => s == 'Menunggu'
    ? 'Dibuka'
    : s == 'Diproses'
    ? 'Ditangani'
    : s;
