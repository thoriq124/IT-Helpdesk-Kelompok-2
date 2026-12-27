import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/api_config.dart';
import '../core/app_theme.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/floating_capsule_nav.dart';
import '../widgets/photo_picker_sheet.dart';

class TicketDetailScreen extends StatefulWidget {
  final int ticketId;
  final bool fromHistory;
  final ValueChanged<String>? onTabSelect;
  const TicketDetailScreen({
    super.key,
    required this.ticketId,
    this.fromHistory = false,
    this.onTabSelect,
  });

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  TicketItem? _ticket;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final app = context.read<AppProvider>();
      final item = await app.repository.fetchTicketDetail(widget.ticketId);
      if (app.currentUser?.role == 'admin' && app.technicians.isEmpty) {
        await app.refreshMetaOptions();
      }
      if (!mounted) return;
      setState(() {
        _ticket = item;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _runAction(
    Future<void> Function() action,
    String successMsg,
  ) async {
    setState(() => _busy = true);
    try {
      await action();
      await _load();
      if (!mounted) return;
      await context.read<AppProvider>().refreshDashboard(silent: true);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMsg)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openImageViewer(String url, String title) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: Text(
                title,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            ),
            InteractiveViewer(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 520),
                child: Image.network(url, fit: BoxFit.contain),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadAttachment(String type, String title) async {
    final picked = await PhotoPickerFlow.openSourceSheet(
      context,
      title: title,
      preferFrontCamera: false,
    );
    if (picked?.file == null || !mounted) return;
    await _runAction(() async {
      await context.read<AppProvider>().repository.uploadTicketAttachment(
        ticketId: widget.ticketId,
        photoFile: picked!.file!,
        attachmentType: type,
      );
    }, 'Foto berhasil diunggah ke server.');
  }

  Future<void> _showVerifyDialog() async {
    String selectedPriority = _ticket?.priority ?? 'Sedang';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Verifikasi Laporan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih tingkat prioritas tiket:',
                style: TextStyle(fontSize: 13, color: AppColors.slate),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: ['Rendah', 'Sedang', 'Tinggi'].map((p) {
                  final active = p == selectedPriority;
                  return ChoiceChip(
                    label: Text(p),
                    selected: active,
                    onSelected: (_) => setModal(() => selectedPriority = p),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Verifikasi'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && mounted) {
      await _runAction(
        () => context.read<AppProvider>().repository.verifyTicket(
          widget.ticketId,
          selectedPriority,
        ),
        'Tiket berhasil diverifikasi.',
      );
    }
  }

  Future<void> _showAssignTechnicianSheet() async {
    final app = context.read<AppProvider>();
    if (app.currentUser?.role == 'admin' && app.technicians.isEmpty) {
      await app.refreshMetaOptions();
    }
    if (!mounted) return;
    final selectedId = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Teknisi Penanganan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ...app.technicians.map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.lightBlueCard,
                      child: const Icon(
                        Icons.build_rounded,
                        size: 18,
                        color: AppColors.blueInk,
                      ),
                    ),
                    title: Text(
                      t.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${t.specialization} • ${t.activeTasks} tugas aktif',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.pop(ctx, t.id),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selectedId != null && mounted) {
      await _runAction(
        () => app.repository.assignTechnician(widget.ticketId, selectedId),
        'Teknisi berhasil ditugaskan.',
      );
    }
  }

  Future<void> _showAddNoteSheet() async {
    final noteCtrl = TextEditingController();
    File? notePhoto;
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tambah Catatan / Foto Pemeriksaan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Tuliskan hasil pemeriksaan atau tindakan...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final res = await PhotoPickerFlow.openSourceSheet(
                        ctx,
                        title: 'Foto Pemeriksaan / Penanganan',
                        preferFrontCamera: false,
                      );
                      if (res?.file != null) {
                        setModal(() => notePhoto = res!.file);
                      }
                    },
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: Text(
                      notePhoto == null ? 'Unggah Foto' : 'Ganti Foto',
                    ),
                  ),
                  if (notePhoto != null) ...[
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.greenText,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Foto siap',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.greenText,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              PrimaryGradientButton(
                label: 'Simpan Catatan',
                onPressed: () {
                  if (noteCtrl.text.trim().length < 5) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Catatan minimal 5 karakter.'),
                      ),
                    );
                    return;
                  }
                  Navigator.pop(ctx, true);
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (submitted == true && mounted) {
      await _runAction(
        () => context.read<AppProvider>().repository.addNote(
          ticketId: widget.ticketId,
          note: noteCtrl.text.trim(),
          photoFile: notePhoto,
        ),
        'Catatan penanganan berhasil disimpan.',
      );
    }
  }

  Future<void> _showTransferDialog() async {
    final reasonCtrl = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Ajukan Pengalihan Tugas'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Jelaskan alasan pengalihan tugas ke Admin...',
            helperText: 'Minimal 8 karakter',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Kirim Pengajuan'),
          ),
        ],
      ),
    );
    if (submitted == true && mounted) {
      await _runAction(
        () => context.read<AppProvider>().repository.requestTransfer(
          widget.ticketId,
          reasonCtrl.text.trim(),
        ),
        'Pengajuan pengalihan tugas berhasil dikirim ke Admin.',
      );
    }
  }

  Future<void> _showCompleteSheet() async {
    final summaryCtrl = TextEditingController();
    final actionCtrl = TextEditingController();
    File? proofPhoto;
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hasil Penanganan Tiket',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: summaryCtrl,
                  decoration: InputDecoration(
                    labelText: 'Ringkasan Hasil Perbaikan',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: actionCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Tindakan yang Dilakukan',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final res = await PhotoPickerFlow.openSourceSheet(
                      ctx,
                      title: 'Unggah Bukti Perbaikan',
                      preferFrontCamera: false,
                    );
                    if (res?.file != null) {
                      setModal(() => proofPhoto = res!.file);
                    }
                  },
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: Text(
                    proofPhoto == null
                        ? 'Unggah Foto Bukti Perbaikan'
                        : 'Foto Bukti Terpilih (Ganti)',
                  ),
                ),
                if (proofPhoto != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      proofPhoto!,
                      height: 120,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                PrimaryGradientButton(
                  label: 'Kirim ke Admin',
                  onPressed: () {
                    if (summaryCtrl.text.trim().isEmpty ||
                        actionCtrl.text.trim().isEmpty) {
                      return;
                    }
                    Navigator.pop(ctx, true);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (submitted == true && mounted) {
      await _runAction(
        () => context.read<AppProvider>().repository.completeTicket(
          ticketId: widget.ticketId,
          summary: summaryCtrl.text.trim(),
          actionTaken: actionCtrl.text.trim(),
          photoFile: proofPhoto,
        ),
        'Hasil dikirim ke Admin untuk disetujui.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.currentUser;
    final token = app.apiService.token;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: Text(_ticket?.ticketNumber ?? 'Detail Tiket')),
      bottomNavigationBar: user?.role == 'teknisi' && widget.onTabSelect != null
          ? TechnicianNav(
              activeId: widget.fromHistory ? 'history' : 'tasks',
              newCount: app.tickets.where((t) => t.isNewTask).length,
              onSelect: (id) {
                Navigator.pop(context);
                widget.onTabSelect!(id);
              },
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null || _ticket == null
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  ServerErrorCard(
                    message: _error ?? 'Tiket tidak ditemukan.',
                    onRetry: _load,
                  ),
                ],
              )
            : _buildContent(_ticket!, user!, token),
      ),
    );
  }

  Widget _buildContent(TicketItem t, AppUser user, String? token) {
    final technician = user.role == 'teknisi';
    final editable =
        technician &&
        !widget.fromHistory &&
        t.technicianId == user.id &&
        t.status != 'Selesai' &&
        (t.isNewTask ||
            t.assignmentState == 'confirmed' ||
            t.assignmentState == 'in_progress');
    final issuePhoto = ApiConfig.protectedImageUrl(t.photoUrl, token);
    final devicePhoto = ApiConfig.protectedImageUrl(t.devicePhotoUrl, token);
    final proofPhoto = ApiConfig.protectedImageUrl(
      t.resolution?.proofPhotoUrl,
      token,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
      children: [
        // Main Info Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    t.ticketNumber,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.blueInk,
                    ),
                  ),
                  StatusBadge(
                    label: technician
                        ? (t.technicianId != user.id
                              ? 'Dialihkan'
                              : ticketLabel(t.taskLabel))
                        : ticketLabel(t.status),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                t.title,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t.description,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.slate,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(color: AppColors.border),
              const SizedBox(height: 8),
              _MetaRow(label: 'Kategori', value: t.category),
              _MetaRow(label: 'Perangkat', value: t.device),
              _MetaRow(
                label: 'Pelapor',
                value: '${t.reporterName} (${t.reporterDivision})',
              ),
              _MetaRow(label: 'Prioritas', value: t.priority),
              _MetaRow(
                label: 'Teknisi',
                value: t.technicianName ?? 'Belum ditugaskan',
              ),
              _MetaRow(label: 'Dibuat', value: t.createdAt),
            ],
          ),
        ),

        // Issue & Device Photos
        if (issuePhoto != null) ...[
          const SizedBox(height: 14),
          _PhotoCard(
            title: 'Foto Kendala',
            imageUrl: issuePhoto,
            caption: t.photoName ?? 'Lampiran kendala',
            onTap: () => _openImageViewer(issuePhoto, 'Foto Kendala'),
          ),
        ],
        if (devicePhoto != null) ...[
          const SizedBox(height: 14),
          _PhotoCard(
            title: 'Foto Perangkat',
            imageUrl: devicePhoto,
            caption: 'Dokumentasi perangkat',
            onTap: () => _openImageViewer(devicePhoto, 'Foto Perangkat'),
          ),
        ],

        // Role Action Buttons
        const SizedBox(height: 16),
        if (user.role == 'karyawan' && t.status != 'Selesai')
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => _uploadAttachment('issue', 'Unggah Lampiran Tiket'),
            icon: const Icon(Icons.add_a_photo_outlined, size: 18),
            label: const Text('Unggah / Ganti Foto Lampiran'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),

        if (t.awaitingApproval) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Ditangani · Hasil perbaikan menunggu persetujuan Admin.',
            ),
          ),
          if (user.role == 'admin')
            PrimaryGradientButton(
              label: 'Tinjau dan setujui hasil',
              loading: _busy,
              onPressed: () async {
                final yes = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Selesaikan tiket?'),
                    content: SingleChildScrollView(
                      child: Text(
                        '${t.resolution?.summary ?? ""}\n\n${t.resolution?.actionTaken ?? ""}\n\nStatus selesai bersifat final.',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Kembali'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Setujui'),
                      ),
                    ],
                  ),
                );
                if (!mounted || yes != true) return;
                await _runAction(() async {
                  await context.read<AppProvider>().apiService.post(
                    'tickets/${t.id}/approve',
                  );
                }, 'Tiket selesai.');
              },
            ),
        ],
        if (user.role == 'admin' &&
            t.status != 'Selesai' &&
            !t.awaitingApproval &&
            t.assignmentState != 'reassignment_requested') ...[
          if (!t.isVerified) ...[
            PrimaryGradientButton(
              label: 'Verifikasi Laporan',
              loading: _busy,
              onPressed: _showVerifyDialog,
            ),
            const SizedBox(height: 10),
          ],
          PrimaryGradientButton(
            label: t.technicianId == null
                ? 'Tugaskan Teknisi'
                : 'Tugaskan Ulang Teknisi',
            loading: _busy,
            onPressed: _showAssignTechnicianSheet,
          ),
        ],
        if (technician || t.notes.isNotEmpty) ...[
          Card(
            color: Colors.white,
            elevation: 0,
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Catatan penanganan (${t.notes.length})',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (editable)
                        TextButton(
                          onPressed: _busy ? null : _showAddNoteSheet,
                          child: const Text('+ Tambah'),
                        ),
                    ],
                  ),
                  if (t.notes.isEmpty)
                    const Text(
                      'Belum ada catatan penanganan.',
                      style: TextStyle(fontSize: 12, color: AppColors.slate),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...t.notes.map((n) {
            final nPhoto = ApiConfig.protectedImageUrl(n.photoUrl, token);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n.description,
                    style: const TextStyle(fontSize: 13, color: AppColors.ink),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${n.actor} • ${n.timestamp}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.slate,
                    ),
                  ),
                  if (nPhoto != null) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _openImageViewer(nPhoto, 'Foto Pemeriksaan'),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          nPhoto,
                          height: 130,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],

        if (editable) ...[
          if (t.isNewTask)
            PrimaryGradientButton(
              label: 'Konfirmasi Penugasan',
              loading: _busy,
              onPressed: () => _runAction(
                () => context.read<AppProvider>().repository.confirmAssignment(
                  t.id,
                ),
                'Tugas berhasil dikonfirmasi.',
              ),
            ),
          if (t.assignmentState == 'confirmed')
            PrimaryGradientButton(
              label: 'Mulai Penanganan',
              loading: _busy,
              onPressed: () => _runAction(
                () =>
                    context.read<AppProvider>().repository.startHandling(t.id),
                'Penanganan dimulai.',
              ),
            ),
          if (t.assignmentState == 'in_progress') ...[
            PrimaryGradientButton(
              label: 'Ajukan Hasil Perbaikan',
              loading: _busy,
              onPressed: _showCompleteSheet,
            ),
          ],
        ],
        if (technician) ...[
          if (t.assignmentState == 'reassignment_requested' &&
              t.technicianId == user.id)
            const Text('Menunggu keputusan Admin atas pengalihan tugas.'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    useSafeArea: true,
                    builder: (_) => SafeArea(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(18),
                        children: _timeline(t),
                      ),
                    ),
                  ),
                  child: const Text(
                    'Timeline Status',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              if (editable) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.amberText,
                      backgroundColor: AppColors.amberBg,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      side: const BorderSide(color: Color(0xFFF2CD94)),
                    ),
                    onPressed: _busy ? null : _showTransferDialog,
                    icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                    label: const Text(
                      'Ajukan Pengalihan',
                      style: TextStyle(fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],

        // Resolution Card
        if (t.resolution != null) ...[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.greenBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 20,
                      color: AppColors.greenText,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Hasil Perbaikan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.greenText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  t.resolution!.summary,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  t.resolution!.actionTaken,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
                ),
                const SizedBox(height: 6),
                Text(
                  'Dikerjakan oleh ${t.resolution!.technicianName} • ${t.resolution!.completedAt}',
                  style: const TextStyle(fontSize: 11, color: AppColors.slate),
                ),
                if (proofPhoto != null) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () =>
                        _openImageViewer(proofPhoto, 'Bukti Perbaikan'),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        proofPhoto,
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],

        if (!technician) ...[const SizedBox(height: 18), ..._timeline(t)],
      ],
    );
  }

  List<Widget> _timeline(TicketItem t) => [
    const Text(
      'Riwayat Perkembangan',
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
    ),
    const SizedBox(height: 10),
    ...t.timeline.map(
      (h) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                color: AppColors.gradientStart,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    h.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    h.description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.slate,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${h.actor} • ${h.timestamp}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.subtle,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    if (t.timeline.isEmpty) const Text('Belum ada riwayat perkembangan.'),
  ];
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.slate),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  final String title;
  final String imageUrl;
  final String caption;
  final VoidCallback onTap;

  const _PhotoCard({
    required this.title,
    required this.imageUrl,
    required this.caption,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                imageUrl,
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 120,
                  color: AppColors.canvas,
                  alignment: Alignment.center,
                  child: const Text('Gagal memuat foto dari server'),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            caption,
            style: const TextStyle(fontSize: 11.5, color: AppColors.slate),
          ),
        ],
      ),
    );
  }
}
