import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/floating_capsule_nav.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'ticket_detail_screen.dart';

class TeknisiShell extends StatefulWidget {
  const TeknisiShell({super.key});

  @override
  State<TeknisiShell> createState() => _TeknisiShellState();
}

class _TeknisiShellState extends State<TeknisiShell> {
  String _activeTab = 'home'; // home | tasks | history | profile
  String _summaryFilter = 'total'; // total | new | process | done
  String _taskFilter = 'Semua';
  String _historyFilter = 'Semua';
  final _tasksQuery = TextEditingController();
  final _historyQuery = TextEditingController();

  @override
  void dispose() {
    _tasksQuery.dispose();
    _historyQuery.dispose();
    super.dispose();
  }

  void _selectTab(String id) {
    FocusScope.of(context).unfocus();
    setState(() => _activeTab = id);
    if (id == 'tasks' || id == 'history') {
      context.read<AppProvider>().refreshDashboard(silent: true);
    }
  }

  void _openTicket(int ticketId, {bool fromHistory = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TicketDetailScreen(
          ticketId: ticketId,
          fromHistory: fromHistory,
          onTabSelect: _selectTab,
        ),
      ),
    );
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  List<TicketItem> _filteredSummary(List<TicketItem> all) {
    switch (_summaryFilter) {
      case 'new':
        return all.where((t) => t.isNewTask).toList();
      case 'process':
        return all.where((t) => t.inProgress).toList();
      case 'done':
        return all.where((t) => t.status == 'Selesai').toList();
      default:
        return all;
    }
  }

  String _summaryListTitle() {
    switch (_summaryFilter) {
      case 'new':
        return 'Tugas Baru';
      case 'process':
        return 'Sedang Ditangani';
      case 'done':
        return 'Tugas Selesai';
      default:
        return 'Semua Penugasan';
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.currentUser!;
    final newCount =
        app.counts['tugas_baru'] ??
        app.tickets.where((t) => t.isNewTask).length;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            if (_activeTab == 'home') _buildDashboard(app, user),
            if (_activeTab == 'tasks') _buildList(app, history: false),
            if (_activeTab == 'history') _buildList(app, history: true),
            if (_activeTab == 'profile') const ProfileTabView(),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: TechnicianNav(
                activeId: _activeTab,
                onSelect: _selectTab,
                newCount: newCount,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard(AppProvider app, AppUser user) {
    final totalCount = app.counts['total'] ?? app.tickets.length;
    final newCount =
        app.counts['tugas_baru'] ??
        app.tickets.where((t) => t.isNewTask).length;
    final processCount =
        app.counts['diproses'] ?? app.tickets.where((t) => t.inProgress).length;
    final doneCount =
        app.counts['selesai'] ??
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
            subtitle: user.specialization ?? user.department,
            unreadCount: app.unreadNotifications,
            onProfileTap: () => setState(() => _activeTab = 'profile'),
            onNotificationTap: _openNotifications,
          ),
          const SizedBox(height: 16),
          WelcomeBanner(
            roleIcon: Icons.build_outlined,
            title: 'Kelola Penugasan IT',
            description:
                'Konfirmasi tugas baru, perbarui progres, dan unggah bukti perbaikan.',
            ctaLabel: 'Lihat Daftar Tugas',
            ctaIcon: Icons.assignment_turned_in_outlined,
            onCtaTap: () => setState(() => _activeTab = 'tasks'),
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
            title: 'Ringkasan tugas',
            activeId: _summaryFilter,
            onSelect: (id) => setState(() => _summaryFilter = id),
            items: [
              SummaryCardSpec(
                id: 'total',
                label: 'Total penugasan',
                count: totalCount,
                icon: Icons.confirmation_number_outlined,
                tone: SummaryTone.total,
              ),
              SummaryCardSpec(
                id: 'new',
                label: 'Tugas baru',
                count: newCount,
                icon: Icons.schedule_rounded,
                tone: SummaryTone.waiting,
              ),
              SummaryCardSpec(
                id: 'process',
                label: 'Sedang ditangani',
                count: processCount,
                icon: Icons.autorenew_rounded,
                tone: SummaryTone.progress,
              ),
              SummaryCardSpec(
                id: 'done',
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
                    if (_summaryFilter == 'new') {
                      _taskFilter = 'Tugas Baru';
                    } else if (_summaryFilter == 'process') {
                      _taskFilter = 'Diproses';
                    } else if (_summaryFilter == 'done') {
                      _taskFilter = 'Selesai';
                    } else {
                      _taskFilter = 'Semua';
                    }
                    _tasksQuery.clear();
                    _activeTab = 'tasks';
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
            _emptyState('Belum ada tugas pada kategori ini')
          else
            ...filtered
                .take(6)
                .map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TicketListCard(
                      ticket: t,
                      statusLabel: t.awaitingApproval
                          ? t.displayStatus
                          : ticketLabel(t.taskLabel),
                      subtitle: '${t.reporterName} • ${t.device}',
                      meta: 'Ditugaskan ${t.shortDate}',
                      onTap: () => _openTicket(t.id),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildList(AppProvider app, {required bool history}) {
    final filters = history
        ? ['Semua', 'Selesai', 'Dialihkan']
        : ['Semua', 'Tugas Baru', 'Diproses', 'Selesai'];
    final selected = history ? _historyFilter : _taskFilter;
    final controller = history ? _historyQuery : _tasksQuery;
    String label(TicketItem t) => history
        ? t.historyStatus ??
              (t.technicianId == app.currentUser?.id ? 'Selesai' : 'Dialihkan')
        : t.taskLabel;
    final matches = (history ? app.workHistory : app.tickets)
        .where(
          (t) =>
              (selected == 'Semua' || label(t) == selected) &&
              t.matchesSearch(controller.text),
        )
        .toList();
    return RefreshIndicator(
      onRefresh: () => app.refreshDashboard(),
      child: ListView(
        key: ValueKey(history),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
        children: [
          Text(
            history ? 'Riwayat Pekerjaan' : 'Daftar Tugas Saya',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: history
                  ? 'Cari riwayat tiket'
                  : 'Cari nomor tiket, judul, atau pelapor',
              hintStyle: const TextStyle(fontSize: 13, color: AppColors.slate),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () => setState(controller.clear),
                      icon: const Icon(Icons.close),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final f in filters)
                Expanded(
                  flex: f == 'Tugas Baru'
                      ? 13
                      : f == 'Diproses'
                      ? 11
                      : 10,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Semantics(
                      selected: selected == f,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: selected == f
                              ? Colors.white
                              : AppColors.slate,
                          backgroundColor: selected == f
                              ? AppColors.gradientStart
                              : Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => setState(() {
                          if (history) {
                            _historyFilter = f;
                          } else {
                            _taskFilter = f;
                          }
                        }),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            ticketLabel(f),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (app.dashboardError != null)
            ServerErrorCard(
              message: app.dashboardError!,
              onRetry: () => app.refreshDashboard(),
            ),
          if (app.loadingDashboard)
            const LinearProgressIndicator()
          else if (matches.isEmpty && app.dashboardError == null)
            _emptyState(
              controller.text.trim().isNotEmpty
                  ? 'Tidak ada tiket yang cocok dengan pencarian.'
                  : selected != 'Semua'
                  ? 'Belum ada tugas dengan status $selected.'
                  : history
                  ? 'Belum ada riwayat pekerjaan.'
                  : 'Belum ada penugasan.',
            ),
          for (final t in matches)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TicketListCard(
                ticket: t,
                statusLabel: history
                    ? label(t)
                    : t.awaitingApproval
                    ? t.displayStatus
                    : ticketLabel(label(t)),
                subtitle: history
                    ? 'Pelapor: ${t.reporterName}'
                    : '${t.reporterName} · ${t.reporterDivision}',
                meta: history
                    ? t.shortDate
                    : '${t.shortDate} · Prioritas ${t.priority}',
                onTap: () => _openTicket(t.id, fromHistory: history),
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyState(String msg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        const Icon(
          Icons.assignment_outlined,
          size: 36,
          color: AppColors.subtle,
        ),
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
