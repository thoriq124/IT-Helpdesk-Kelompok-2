import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/floating_capsule_nav.dart';
import '../widgets/photo_picker_sheet.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'ticket_detail_screen.dart';

class KaryawanShell extends StatefulWidget {
  const KaryawanShell({super.key});

  @override
  State<KaryawanShell> createState() => _KaryawanShellState();
}

class _KaryawanShellState extends State<KaryawanShell> {
  String _activeTab = 'home'; // home | tickets | profile
  String _summaryFilter = 'total'; // total | Menunggu | Diproses | Selesai
  String _listFilter = 'Semua';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateTicket() async {
    try {
      await context.read<AppProvider>().refreshMetaOptions();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      return;
    }
    if (!mounted) return;
    if (context.read<AppProvider>().categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kategori belum tersedia. Hubungi Admin.'),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateTicketScreen()),
    );
  }

  void _openTicket(int ticketId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TicketDetailScreen(ticketId: ticketId)),
    );
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  List<TicketItem> _filteredSummary(List<TicketItem> all) {
    if (_summaryFilter == 'total') return all;
    return all.where((t) => t.status == _summaryFilter).toList();
  }

  String _summaryListTitle() {
    switch (_summaryFilter) {
      case 'Menunggu':
        return 'Tiket Dibuka';
      case 'Diproses':
        return 'Tiket Ditangani';
      case 'Selesai':
        return 'Tiket Selesai';
      default:
        return 'Semua Tiket Saya';
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.currentUser!;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            if (_activeTab == 'home') _buildDashboard(app, user),
            if (_activeTab == 'tickets') _buildTicketsTab(app),
            if (_activeTab == 'profile') const ProfileTabView(),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FloatingCapsuleNav(
                activeId: _activeTab,
                onSelect: (id) {
                  if (id == 'create') {
                    _openCreateTicket();
                    return;
                  }
                  setState(() => _activeTab = id);
                },
                items: const [
                  CapsuleNavItem(
                    id: 'home',
                    label: 'Beranda',
                    icon: Icons.home_rounded,
                  ),
                  CapsuleNavItem(
                    id: 'tickets',
                    label: 'Tiket',
                    icon: Icons.confirmation_number_outlined,
                  ),
                  CapsuleNavItem(
                    id: 'create',
                    label: 'Buat Tiket',
                    icon: Icons.add_rounded,
                  ),
                  CapsuleNavItem(
                    id: 'profile',
                    label: 'Profil',
                    icon: Icons.person_outline_rounded,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard(AppProvider app, AppUser user) {
    final totalCount = app.counts['total'] ?? app.tickets.length;
    final waitingCount = app.counts['waiting'] ??
        app.tickets.where((t) => t.status == 'Menunggu').length;
    final processCount = app.counts['in_progress'] ??
        app.tickets.where((t) => t.status == 'Diproses').length;
    final doneCount = app.counts['done'] ??
        app.tickets.where((t) => t.status == 'Selesai').length;
    final filtered = _filteredSummary(app.tickets);

    return RefreshIndicator(
      onRefresh: () => app.refreshDashboard(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
        children: [
          DashboardHeader(
            user: user,
            token: app.apiService.token,
            subtitle: user.department,
            unreadCount: app.unreadNotifications,
            onProfileTap: () => setState(() => _activeTab = 'profile'),
            onNotificationTap: _openNotifications,
          ),
          const SizedBox(height: 16),
          WelcomeBanner(
            roleIcon: Icons.person_outline_rounded,
            title: 'Ada kendala perangkat IT?',
            description:
                'Laporkan kendala Anda agar tim teknisi kami segera membantu.',
            ctaLabel: 'Buat Tiket Baru',
            ctaIcon: Icons.add_circle_outline_rounded,
            onCtaTap: _openCreateTicket,
          ),
          if (app.dashboardError != null) ...[
            const SizedBox(height: 14),
            ServerErrorCard(
              message: app.dashboardError!,
              onRetry: () => app.refreshDashboard(),
            ),
          ],
          const SizedBox(height: 18),
          SummaryGrid(
            title: 'Ringkasan Tiket',
            activeId: _summaryFilter,
            onSelect: (id) => setState(() => _summaryFilter = id),
            items: [
              SummaryCardSpec(
                id: 'total',
                label: 'Total',
                count: totalCount,
                icon: Icons.confirmation_number_outlined,
                tone: SummaryTone.total,
              ),
              SummaryCardSpec(
                id: 'Menunggu',
                label: 'Dibuka',
                count: waitingCount,
                icon: Icons.schedule_rounded,
                tone: SummaryTone.waiting,
              ),
              SummaryCardSpec(
                id: 'Diproses',
                label: 'Ditangani',
                count: processCount,
                icon: Icons.autorenew_rounded,
                tone: SummaryTone.progress,
              ),
              SummaryCardSpec(
                id: 'Selesai',
                label: 'Selesai',
                count: doneCount,
                icon: Icons.check_circle_outline_rounded,
                tone: SummaryTone.done,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _summaryListTitle(),
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _listFilter =
                        _summaryFilter == 'total' ? 'Semua' : _summaryFilter;
                    _activeTab = 'tickets';
                  });
                },
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.blueInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (app.loadingDashboard && app.tickets.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filtered.isEmpty)
            _EmptyBox(
              title: 'Belum ada tiket pada kategori ini',
              subtitle:
                  'Buat laporan baru jika Anda mengalami kendala perangkat atau aplikasi.',
            )
          else
            ...filtered.take(6).map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TicketListCard(
                      ticket: t,
                      statusLabel: t.displayStatus,
                      meta: '${t.category} • ${t.shortDate}',
                      onTap: () => _openTicket(t.id),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildTicketsTab(AppProvider app) {
    final filtered = app.tickets.where((t) {
      final matchStatus = _listFilter == 'Semua' || t.status == _listFilter;
      final q = _searchQuery.trim().toLowerCase();
      final matchQuery = q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          t.ticketNumber.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q);
      return matchStatus && matchQuery;
    }).toList();

    return RefreshIndicator(
      onRefresh: () => app.refreshDashboard(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
        children: [
          const Text(
            'Daftar Tiket Saya',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Cari nomor tiket, kendala, atau kategori...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Semua', 'Menunggu', 'Diproses', 'Selesai'].map((s) {
                final active = s == _listFilter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(ticketLabel(s)),
                    selected: active,
                    selectedColor: AppColors.lightBlueCard,
                    onSelected: (_) => setState(() => _listFilter = s),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const _EmptyBox(
              title: 'Tidak ada tiket ditemukan',
              subtitle:
                  'Coba ubah filter status atau kata kunci pencarian Anda.',
            )
          else
            ...filtered.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TicketListCard(
                  ticket: t,
                  statusLabel: t.displayStatus,
                  subtitle: t.device,
                  meta: '${t.category} • ${t.shortDate}',
                  onTap: () => _openTicket(t.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CreateTicketScreen extends StatefulWidget {
  const CreateTicketScreen({super.key});

  @override
  State<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends State<CreateTicketScreen> {
  int? _categoryId;
  int? _deviceId;
  final _deviceManualCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  File? _photoFile;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppProvider>();
    if (app.categories.isNotEmpty) {
      _categoryId = app.categories.first.id;
    } else {
      app.refreshMetaOptions().then((_) {
        if (mounted && app.categories.isNotEmpty) {
          setState(() => _categoryId = app.categories.first.id);
        }
      });
    }
  }

  @override
  void dispose() {
    _deviceManualCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final res = await PhotoPickerFlow.openSourceSheet(
      context,
      title: 'Unggah Foto Kendala',
      preferFrontCamera: false,
      allowRemove: _photoFile != null,
    );
    if (res == null) return;
    setState(() {
      if (res.removed) {
        _photoFile = null;
      } else if (res.file != null) {
        _photoFile = res.file;
      }
    });
  }

  Future<void> _submit() async {
    final app = context.read<AppProvider>();
    if (_categoryId == null) {
      setState(() => _error = 'Pilih kategori kendala terlebih dahulu.');
      return;
    }
    if (_titleCtrl.text.trim().isEmpty || _descCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Judul dan deskripsi kendala wajib diisi.');
      return;
    }
    String deviceLabel = _deviceManualCtrl.text.trim();
    if (_deviceId != null) {
      final found = app.devices.where((d) => d.id == _deviceId);
      if (found.isNotEmpty) deviceLabel = found.first.name;
    }
    if (deviceLabel.isEmpty) {
      setState(() => _error = 'Pilih atau tuliskan nama perangkat.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await app.repository.createTicket(
        categoryId: _categoryId!,
        deviceId: _deviceId,
        deviceLabel: deviceLabel,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        photoFile: _photoFile,
      );
      await app.refreshDashboard(silent: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tiket laporan berhasil dikirim ke server.'),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final filteredDevices =
        app.devices.where((d) => d.categoryId == _categoryId).toList();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('Buat Tiket Laporan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
        children: [
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.redBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.redText,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          const Text(
            'Kategori Kendala',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: app.categories.map((c) {
              final active = c.id == _categoryId;
              return ChoiceChip(
                label: Text(c.name),
                selected: active,
                selectedColor: AppColors.lightBlueCard,
                onSelected: (_) {
                  setState(() {
                    _categoryId = c.id;
                    _deviceId = null;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            'Perangkat',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          if (filteredDevices.isNotEmpty)
            DropdownButtonFormField<int>(
              initialValue: _deviceId,
              hint: const Text('Pilih perangkat dari daftar'),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
              items: filteredDevices
                  .map(
                    (d) => DropdownMenuItem(value: d.id, child: Text(d.name)),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _deviceId = v),
            ),
          const SizedBox(height: 10),
          TextField(
            controller: _deviceManualCtrl,
            decoration: InputDecoration(
              hintText: 'Atau tulis nama/kode perangkat secara manual',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Judul Kendala',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _titleCtrl,
            decoration: InputDecoration(
              hintText: 'Contoh: Laptop tidak bisa terhubung ke WiFi kantor',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Deskripsi Kendala',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _descCtrl,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Jelaskan kronologi dan pesan error yang muncul...',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Foto Kendala (Opsional)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickPhoto,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: _photoFile == null
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          color: AppColors.blueInk,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Unggah Foto (Kamera / Galeri)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.blueInk,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            _photoFile!,
                            height: 170,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Ketuk untuk mengganti atau menghapus foto',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.slate,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 24),
          PrimaryGradientButton(
            label: 'Kirim Laporan Tiket',
            loading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  final String title;
  final String subtitle;
  const _EmptyBox({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.inbox_outlined, size: 36, color: AppColors.subtle),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.slate),
          ),
        ],
      ),
    );
  }
}
