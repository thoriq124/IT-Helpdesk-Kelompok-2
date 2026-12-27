import 'package:flutter/material.dart';
import 'master_screen.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/floating_capsule_nav.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'ticket_detail_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  String _activeTab = 'home';
  String _masterKind = 'devices';
  String _summaryFilter = 'total';
  String _statusFilter = 'Semua';
  String _priorityFilter = 'Semua';
  String _searchQuery = '';

  List<TransferRequestItem> _allTransfers = [];
  bool _loadingTransfers = false;
  String? _transfersError;

  Future<void> _loadTransfers() async {
    setState(() {
      _loadingTransfers = true;
      _transfersError = null;
    });
    try {
      final list = await context
          .read<AppProvider>()
          .repository
          .fetchTransfers();
      if (!mounted) return;
      setState(() {
        _allTransfers = list;
        _loadingTransfers = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _transfersError = e.toString();
        _loadingTransfers = false;
      });
    }
  }

  void _selectTab(String id) {
    setState(() => _activeTab = id);
    if (id == 'transfers') {
      _loadTransfers();
    }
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
        return 'Semua Tiket Masuk';
    }
  }

  Future<void> _openTransferDecision(TransferRequestItem tr) async {
    final app = context.read<AppProvider>();
    if (app.technicians.isEmpty) {
      await app.refreshMetaOptions();
    }
    if (!mounted) return;

    final noteCtrl = TextEditingController();
    int? replacementId;
    final candidates = app.technicians
        .where((t) => t.id != tr.fromTechnicianId)
        .toList();
    if (candidates.isNotEmpty) {
      replacementId = candidates.first.id;
    }

    final decision = await showModalBottomSheet<String>(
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
                Text(
                  'Pengalihan ${tr.ticketNumber}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tr.ticketTitle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Dari: ${tr.fromTechnicianName} (${tr.fromTechnicianSpec})',
                  style: const TextStyle(fontSize: 12, color: AppColors.slate),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amberBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Alasan: ${tr.reason}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.amberText,
                    ),
                  ),
                ),
                if (tr.status == 'Menunggu') ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Teknisi Pengganti (jika disetujui)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<int>(
                    initialValue: replacementId,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: candidates
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text('${c.name} (${c.activeTasks} aktif)'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setModal(() => replacementId = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Catatan Admin',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, 'reject'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.redText,
                            side: const BorderSide(color: Color(0xFFFCA5A5)),
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Tolak'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, 'approve'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.gradientStart,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Setujui & Alihkan'),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 12),
                  Text(
                    'Status: ${tr.status}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (tr.toTechnicianName != null)
                    Text('Dialihkan ke: ${tr.toTechnicianName}'),
                  if (tr.adminNote != null && tr.adminNote!.isNotEmpty)
                    Text('Catatan Admin: ${tr.adminNote}'),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (decision == null || !mounted) return;
    try {
      await app.repository.decideTransfer(
        transferId: tr.id,
        decision: decision,
        adminNote: noteCtrl.text.trim(),
        replacementTechnicianId: decision == 'approve' ? replacementId : null,
      );
      await _loadTransfers();
      await app.refreshDashboard(silent: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            decision == 'approve'
                ? 'Pengalihan disetujui dan teknisi pengganti ditugaskan.'
                : 'Pengajuan pengalihan ditolak.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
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
            if (_activeTab == 'master') MasterScreen(initial: _masterKind),
            if (_activeTab == 'home') _buildDashboard(app, user),
            if (_activeTab == 'tickets') _buildTicketsTab(app),
            if (_activeTab == 'transfers') _buildTransfersTab(),
            if (_activeTab == 'profile') const ProfileTabView(),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FloatingCapsuleNav(
                activeId: _activeTab,
                onSelect: _selectTab,
                items: [
                  const CapsuleNavItem(
                    id: 'home',
                    label: 'Beranda',
                    icon: Icons.home_rounded,
                  ),
                  const CapsuleNavItem(
                    id: 'tickets',
                    label: 'Tiket',
                    icon: Icons.confirmation_number_outlined,
                  ),
                  const CapsuleNavItem(
                    id: 'master',
                    label: 'Kelola Data',
                    icon: Icons.storage_rounded,
                  ),
                  CapsuleNavItem(
                    id: 'transfers',
                    label: 'Pengalihan',
                    icon: Icons.swap_horiz_rounded,
                    badgeCount: app.pendingTransfers.length,
                  ),
                  const CapsuleNavItem(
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
    final waitingCount =
        app.counts['waiting'] ??
        app.tickets.where((t) => t.status == 'Menunggu').length;
    final processCount =
        app.counts['in_progress'] ??
        app.tickets.where((t) => t.status == 'Diproses').length;
    final doneCount =
        app.counts['done'] ??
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
            subtitle: 'ADMIN HELPDESK',
            uppercaseSubtitle: true,
            unreadCount: app.unreadNotifications,
            onProfileTap: () => _selectTab('profile'),
            onNotificationTap: _openNotifications,
          ),
          const SizedBox(height: 16),
          WelcomeBanner(
            roleIcon: Icons.shield_outlined,
            title: 'Pantau & Kelola Tiket IT',
            description:
                'Verifikasi laporan masuk, tugaskan teknisi, dan pantau penyelesaian.',
            ctaLabel: 'Kelola Semua Tiket',
            ctaIcon: Icons.list_alt_rounded,
            onCtaTap: () => _selectTab('tickets'),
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
          const SizedBox(height: 14),
          const Text(
            'Data master',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Row(
            children: [
              for (final k in titles.keys)
                Expanded(
                  child: Card(
                    elevation: 0,
                    color: Colors.white,
                    child: InkWell(
                      onTap: () => setState(() {
                        _masterKind = k;
                        _activeTab = 'master';
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          children: [
                            Icon(icons[k], color: const Color(0xff2563eb)),
                            Text(
                              (app.counts[k == 'categories'
                                          ? 'ticket_categories'
                                          : k] ??
                                      0)
                                  .toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            Text(
                              k == 'categories' ? 'Kategori' : titles[k]!,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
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
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _statusFilter = _summaryFilter == 'total'
                        ? 'Semua'
                        : _summaryFilter;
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
            _emptyCard('Belum ada tiket pada kategori ini')
          else
            ...filtered
                .take(6)
                .map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TicketListCard(
                      ticket: t,
                      statusLabel: t.displayStatus,
                      subtitle:
                          '${t.reporterName} • ${t.technicianName ?? "Belum ditugaskan"}',
                      meta: '${t.priority} • ${t.shortDate}',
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
      final matchStatus = _statusFilter == 'Semua' || t.status == _statusFilter;
      final matchPriority =
          _priorityFilter == 'Semua' || t.priority == _priorityFilter;
      final q = _searchQuery.trim().toLowerCase();
      final matchQuery =
          q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          t.ticketNumber.toLowerCase().contains(q) ||
          t.reporterName.toLowerCase().contains(q);
      return matchStatus && matchPriority && matchQuery;
    }).toList();

    return RefreshIndicator(
      onRefresh: () => app.refreshDashboard(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
        children: [
          const Text(
            'Daftar Semua Tiket',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Cari nomor tiket, kendala, atau pelapor...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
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
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Semua', 'Menunggu', 'Diproses', 'Selesai'].map((s) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(ticketLabel(s)),
                    selected: _statusFilter == s,
                    selectedColor: AppColors.lightBlueCard,
                    onSelected: (_) => setState(() => _statusFilter = s),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Semua', 'Tinggi', 'Sedang', 'Rendah'].map((p) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text('Prioritas: $p'),
                    selected: _priorityFilter == p,
                    selectedColor: AppColors.amberBg,
                    onSelected: (_) => setState(() => _priorityFilter = p),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            _emptyCard('Tidak ada tiket yang sesuai filter')
          else
            ...filtered.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TicketListCard(
                  ticket: t,
                  statusLabel: t.displayStatus,
                  subtitle:
                      '${t.reporterName} • ${t.technicianName ?? "Belum ditugaskan"}',
                  meta: '${t.priority} • ${t.shortDate}',
                  onTap: () => _openTicket(t.id),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTransfersTab() {
    return RefreshIndicator(
      onRefresh: _loadTransfers,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
        children: [
          const Text(
            'Pengajuan Pengalihan Tugas',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          if (_loadingTransfers)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_transfersError != null)
            ServerErrorCard(message: _transfersError!, onRetry: _loadTransfers)
          else if (_allTransfers.isEmpty)
            _emptyCard('Belum ada pengajuan pengalihan tugas')
          else
            ..._allTransfers.map(
              (tr) => GestureDetector(
                onTap: () => _openTransferDecision(tr),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tr.ticketNumber,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.blueInk,
                            ),
                          ),
                          StatusBadge(label: tr.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr.ticketTitle,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Teknisi: ${tr.fromTechnicianName} • ${tr.shortDate}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.slate,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr.reason,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyCard(String msg) => Container(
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
          msg,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ],
    ),
  );
}
