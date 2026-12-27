import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/api_config.dart';
import '../core/app_theme.dart';
import '../providers/app_provider.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/photo_picker_sheet.dart';

class ProfileTabView extends StatelessWidget {
  const ProfileTabView({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Anda akan keluar dari sesi saat ini dan kembali ke halaman login.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.redText,
              foregroundColor: Colors.white,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<AppProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.currentUser;
    if (user == null) return const SizedBox.shrink();

    return RefreshIndicator(
      onRefresh: () => app.refreshDashboard(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
        children: [
          const Text(
            'Profil & Pengaturan',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          // Single identity card with single avatar (no duplicate avatar or edit buttons here)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D182334),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    UserAvatarCircle(
                      avatarUrl: user.avatarUrl,
                      token: app.apiService.token,
                      initials: user.initials,
                      size: 56,
                      gradientColors: user.role == 'admin'
                          ? const [Color(0xFF142C51), AppColors.gradientStart]
                          : user.role == 'teknisi'
                              ? const [AppColors.blueInk, AppColors.gradientStart]
                              : const [AppColors.gradientStart, AppColors.gradientEnd],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.slate,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.lightBlueCard,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  user.roleName,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.blueInk,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  user.department,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.slate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _InfoChip(
                        label: 'ID Pegawai',
                        value: user.employeeId,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InfoChip(
                        label: 'No. Telepon',
                        value: user.phone.isEmpty ? '-' : user.phone,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Clean menu list (no Ganti Peran Demo, no Reset Data Simulasi)
          _ProfileMenuItem(
            icon: Icons.person_outline_rounded,
            title: 'Ubah Profil',
            subtitle: 'Perbarui foto, nama, divisi, dan kontak',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EditProfileScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _ProfileMenuItem(
            icon: Icons.lock_outline_rounded,
            title: 'Ubah Kata Sandi',
            subtitle: 'Perbarui kata sandi keamanan akun Anda',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _ProfileMenuItem(
            icon: Icons.notifications_none_rounded,
            title: 'Pengaturan Notifikasi',
            subtitle: 'Atur pemberitahuan status tiket dan penugasan',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationSettingsScreen(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _ProfileMenuItem(
            icon: Icons.info_outline_rounded,
            title: 'Tentang IT Helpdesk',
            subtitle: 'Informasi versi aplikasi dan server koneksi',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutHelpdeskScreen()),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded, size: 19),
              label: const Text(
                'Keluar dari Akun',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.redText,
                backgroundColor: AppColors.redBg,
                side: const BorderSide(color: Color(0xFFFCA5A5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  const _InfoChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 10.5, color: AppColors.slate)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.lightBlueCard,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: AppColors.blueInk),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.slate,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 20, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _deptCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _specCtrl;

  File? _pendingAvatarFile;
  bool _removeAvatar = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppProvider>().currentUser!;
    _nameCtrl = TextEditingController(text: user.name);
    _deptCtrl = TextEditingController(text: user.department);
    _phoneCtrl = TextEditingController(text: user.phone);
    _specCtrl = TextEditingController(text: user.specialization ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _deptCtrl.dispose();
    _phoneCtrl.dispose();
    _specCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final user = context.read<AppProvider>().currentUser!;
    final hasAvatar =
        (!_removeAvatar && (user.avatarUrl != null || _pendingAvatarFile != null));
    final result = await PhotoPickerFlow.openSourceSheet(
      context,
      title: 'Ubah Foto Profil',
      preferFrontCamera: true,
      allowRemove: hasAvatar,
    );
    if (result == null) return;
    setState(() {
      if (result.removed) {
        _pendingAvatarFile = null;
        _removeAvatar = true;
      } else if (result.file != null) {
        _pendingAvatarFile = result.file;
        _removeAvatar = false;
      }
    });
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Nama lengkap wajib diisi.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final app = context.read<AppProvider>();
      final user = app.currentUser!;
      await app.updateProfile(
        name: _nameCtrl.text.trim(),
        department: _deptCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        specialization: user.role == 'teknisi' ? _specCtrl.text.trim() : null,
        newAvatarFile: _pendingAvatarFile,
        removeAvatar: _removeAvatar,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perubahan profil berhasil disimpan.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.currentUser!;
    final serverAvatar = _removeAvatar
        ? null
        : ApiConfig.protectedImageUrl(user.avatarUrl, app.apiService.token);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('Ubah Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          // 96x96 circular avatar centered at top with small blue camera badge bottom-right
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Stack(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.primaryGradient,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x18182334),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    child: _pendingAvatarFile != null
                        ? Image.file(_pendingAvatarFile!,
                            width: 96, height: 96, fit: BoxFit.cover)
                        : serverAvatar != null
                            ? Image.network(
                                serverAvatar,
                                width: 96,
                                height: 96,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Text(
                                  user.initials,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              )
                            : Text(
                                user.initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.gradientStart,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.camera_alt_rounded,
                          size: 15, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Ketuk foto untuk mengubah atau menghapus',
              style: TextStyle(fontSize: 12, color: AppColors.slate),
            ),
          ),
          const SizedBox(height: 20),
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.redBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_error!,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.redText)),
            ),
            const SizedBox(height: 14),
          ],
          _LabeledField(label: 'Nama Lengkap', controller: _nameCtrl),
          const SizedBox(height: 14),
          _LabeledField(label: 'Divisi / Departemen', controller: _deptCtrl),
          const SizedBox(height: 14),
          _LabeledField(
            label: 'Nomor Telepon',
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
          ),
          if (user.role == 'teknisi') ...[
            const SizedBox(height: 14),
            _LabeledField(label: 'Spesialisasi', controller: _specCtrl),
          ],
          const SizedBox(height: 24),
          PrimaryGradientButton(
            label: 'Simpan Perubahan',
            loading: _saving,
            onPressed: _save,
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: AppColors.slate)),
            ),
          ),
        ],
      ),
    );
  }
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_currentCtrl.text.isEmpty || _newCtrl.text.length < 6) {
      setState(() => _error = 'Kata sandi baru minimal 6 karakter.');
      return;
    }
    if (_newCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Konfirmasi kata sandi tidak cocok.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AppProvider>().repository.updatePassword(
            _currentCtrl.text,
            _newCtrl.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi berhasil diperbarui.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('Ubah Kata Sandi')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.redBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_error!,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.redText)),
            ),
            const SizedBox(height: 14),
          ],
          _LabeledField(
            label: 'Kata Sandi Saat Ini',
            controller: _currentCtrl,
            obscureText: true,
          ),
          const SizedBox(height: 14),
          _LabeledField(
            label: 'Kata Sandi Baru',
            controller: _newCtrl,
            obscureText: true,
          ),
          const SizedBox(height: 14),
          _LabeledField(
            label: 'Konfirmasi Kata Sandi Baru',
            controller: _confirmCtrl,
            obscureText: true,
          ),
          const SizedBox(height: 24),
          PrimaryGradientButton(
            label: 'Simpan Kata Sandi',
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  Map<String, bool>? _settings;
  bool _loading = true;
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
      final data = await context
          .read<AppProvider>()
          .repository
          .fetchNotificationSettings();
      if (!mounted) return;
      setState(() {
        _settings = data;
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

  Future<void> _toggle(String key, bool value) async {
    if (_settings == null) return;
    final updated = Map<String, bool>.from(_settings!)..[key] = value;
    setState(() => _settings = updated);
    try {
      await context
          .read<AppProvider>()
          .repository
          .updateNotificationSettings(updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('Pengaturan Notifikasi')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: ServerErrorCard(message: _error!, onRetry: _load),
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _SwitchCard(
                      title: 'Notifikasi Aplikasi',
                      subtitle: 'Aktifkan seluruh pemberitahuan IT Helpdesk',
                      value: _settings!['push_enabled'] ?? true,
                      onChanged: (v) => _toggle('push_enabled', v),
                    ),
                    const SizedBox(height: 10),
                    _SwitchCard(
                      title: 'Perubahan Status Tiket',
                      subtitle: 'Pemberitahuan saat tiket diverifikasi atau selesai',
                      value: _settings!['status_updates'] ?? true,
                      onChanged: (v) => _toggle('status_updates', v),
                    ),
                    const SizedBox(height: 10),
                    _SwitchCard(
                      title: 'Penugasan Teknisi',
                      subtitle: 'Notifikasi tugas baru dan konfirmasi teknisi',
                      value: _settings!['assignment_alerts'] ?? true,
                      onChanged: (v) => _toggle('assignment_alerts', v),
                    ),
                    const SizedBox(height: 10),
                    _SwitchCard(
                      title: 'Pengalihan Tugas',
                      subtitle: 'Notifikasi pengajuan dan keputusan pengalihan',
                      value: _settings!['reassignment_alerts'] ?? true,
                      onChanged: (v) => _toggle('reassignment_alerts', v),
                    ),
                    const SizedBox(height: 10),
                    _SwitchCard(
                      title: 'Suara Notifikasi',
                      subtitle: 'Putar nada dering saat notifikasi masuk',
                      value: _settings!['sound_enabled'] ?? true,
                      onChanged: (v) => _toggle('sound_enabled', v),
                    ),
                  ],
                ),
    );
  }
}

class _SwitchCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        activeThumbColor: AppColors.gradientStart,
        title: Text(title,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle,
            style: const TextStyle(fontSize: 11.5, color: AppColors.slate)),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class AboutHelpdeskScreen extends StatelessWidget {
  const AboutHelpdeskScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('Tentang IT Helpdesk')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Image.asset('assets/images/logo-it-helpdesk.png', height: 68),
                const SizedBox(height: 12),
                const Text(
                  'IT Helpdesk Mobile v1.0.0',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Aplikasi pelaporan kendala IT, penugasan teknisi, dan monitoring tiket terpusat berbasis Flutter, PHP Native REST API, dan MySQL/MariaDB.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AppColors.slate, height: 1.5),
                ),
                const SizedBox(height: 16),
                const Divider(color: AppColors.border),
                const SizedBox(height: 10),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Server API Aktif:',
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.slate),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    ApiConfig.baseUrl,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.blueInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType? keyboardType;

  const _LabeledField({
    required this.label,
    required this.controller,
    this.obscureText = false,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.gradientStart, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
