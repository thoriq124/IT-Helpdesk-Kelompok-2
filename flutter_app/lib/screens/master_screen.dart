import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../config/api_config.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/photo_picker_sheet.dart';

const titles = {
  'devices': 'Aset',
  'categories': 'Kategori masalah',
  'departments': 'Divisi',
};
const icons = {
  'devices': Icons.devices_rounded,
  'categories': Icons.layers_outlined,
  'departments': Icons.business,
};
typedef RowData = Map<String, dynamic>;

class MasterScreen extends StatefulWidget {
  final String initial;
  const MasterScreen({super.key, this.initial = 'devices'});
  @override
  State<MasterScreen> createState() => _MasterState();
}

class _MasterState extends State<MasterScreen> {
  late String kind = widget.initial;
  final search = TextEditingController();
  RowData data = {};
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final app = context.read<AppProvider>();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      data = (await app.apiService.get('master'))['data'] as RowData;
    } catch (e) {
      error = e.toString();
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> refresh() async {
    final app = context.read<AppProvider>();
    await load();
    await app.refreshDashboard(silent: true);
  }

  Future<void> edit([RowData? row]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DataForm(kind: kind, row: row, options: data['categories'] as List),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Data tersimpan.')));
      await refresh();
    }
  }

  Future<void> remove(RowData row) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus data?'),
        content: Text(
          'Hapus "${row["name"]}" dari daftar? Data yang sudah dipakai tiket tetap dilindungi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    try {
      await context.read<AppProvider>().apiService.post(
        'master/$kind/${row["id"]}',
        body: {'action': 'delete'},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Data dihapus.')));
      await refresh();
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final readonly = kind == 'departments';
    final rows = ((data[kind] ?? []) as List)
        .cast<RowData>()
        .where(
          (r) => ['name', 'location', 'category', 'code', 'asset_code'].any(
            (k) => (r[k] ?? '').toString().toLowerCase().contains(
              search.text.trim().toLowerCase(),
            ),
          ),
        )
        .toList();
    final token = context.read<AppProvider>().apiService.token;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 130),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [Color(0xff387fe9), Color(0xff159ebd)],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kelola Data',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Aset, kategori kendala, dan referensi divisi',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            children: [
              for (final k in titles.keys)
                ChoiceChip(
                  showCheckmark: false,
                  label: Text(k == 'categories' ? 'Kategori' : titles[k]!),
                  selected: kind == k,
                  onSelected: busy
                      ? null
                      : (_) => setState(() {
                          kind = k;
                          search.clear();
                        }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (busy)
            const LinearProgressIndicator()
          else if (error != null) ...[
            Text(error!),
            TextButton(onPressed: load, child: const Text('Coba lagi')),
          ] else ...[
            TextField(
              controller: search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Cari ${titles[kind]!.toLowerCase()}',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${rows.length} data${readonly ? " · Hanya lihat" : ""}',
                  ),
                ),
                if (!readonly)
                  TextButton.icon(
                    icon: const Icon(Icons.add),
                    onPressed: () => edit(),
                    label: const Text('Tambah'),
                  ),
              ],
            ),
            if (rows.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Tidak ada data yang cocok.',
                  textAlign: TextAlign.center,
                ),
              ),
            for (final row in rows)
              Card(
                elevation: 0,
                color: Colors.white,
                child: ExpansionTile(
                  key: ValueKey('$kind-${row["id"]}'),
                  leading: Icon(icons[kind], color: const Color(0xff2563eb)),
                  title: Text(row['name'].toString()),
                  subtitle: Text(
                    (row['asset_code'] ??
                            row['code'] ??
                            'Kategori #${row["id"]}')
                        .toString(),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ID ${row["id"]} · ${titles[kind]}'),
                    if (kind == 'devices') ...[
                      Text('Kategori  ${row["category"]}'),
                      Text('Lokasi  ${row["location"] ?? "-"}'),
                      if (row['asset_photo'] != null)
                        Image.network(
                          ApiConfig.protectedImageUrl(
                            row['asset_photo'] as String,
                            token,
                          )!,
                          height: 170,
                          errorBuilder: (_, __, ___) =>
                              const Text('Foto gagal dimuat.'),
                        ),
                    ],
                    if (!readonly)
                      Wrap(
                        children: [
                          TextButton.icon(
                            onPressed: () => edit(row),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit'),
                          ),
                          TextButton.icon(
                            onPressed: () => remove(row),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            label: const Text('Hapus'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class DataForm extends StatefulWidget {
  final String kind;
  final RowData? row;
  final List options;
  const DataForm({
    super.key,
    this.kind = 'register',
    this.row,
    this.options = const [],
  });
  @override
  State<DataForm> createState() => _DataFormState();
}

class _DataFormState extends State<DataForm> {
  final form = GlobalKey<FormState>();
  final inputs = <String, TextEditingController>{};
  bool get register => widget.kind == 'register';
  bool get asset => widget.kind == 'devices';
  late List options = widget.options;
  late String? selected = widget.row?['category_id']?.toString();
  bool saving = false, loading = false, hidden = true;
  String? error;
  File? photo;
  @override
  void initState() {
    super.initState();
    if (register) load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      options =
          (await context.read<AppProvider>().apiService.get(
                'auth/departments',
              ))['data']
              as List;
    } catch (e) {
      error = e.toString();
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    for (final c in inputs.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget field(
    String key,
    String label,
    int max, {
    bool optional = false,
    bool secret = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: inputs.putIfAbsent(
          key,
          () => TextEditingController(text: widget.row?[key]?.toString() ?? ''),
        ),
        enabled: !saving,
        maxLength: max,
        autocorrect: !secret,
        obscureText: secret && hidden,
        keyboardType: key == 'email'
            ? TextInputType.emailAddress
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          suffixIcon: key == 'password'
              ? IconButton(
                  icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => hidden = !hidden),
                )
              : null,
        ),
        validator: (v) {
          final s = v ?? '';
          if (!optional && s.trim().isEmpty) return 'Wajib diisi';
          if (key == 'name' && register && s.trim().length < 2)
            return 'Masukkan nama lengkap';
          if (key == 'email' &&
              !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s.trim()))
            return 'Periksa alamat email';
          if (key == 'password' &&
              (s.trim().runes.length < 8 || utf8.encode(s).length > 72))
            return 'Minimal 8 karakter, maksimal 72 byte';
          if (key == 'confirmation' && s != inputs['password']!.text)
            return 'Kata sandi belum sama';
          return null;
        },
      ),
    );
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    if ((asset || register) && selected == null) {
      setState(() => error = 'Pilih divisi atau kategori terlebih dahulu.');
      return;
    }
    final api = context.read<AppProvider>().apiService;
    final fields = inputs.map(
      (k, c) => MapEntry(
        k,
        ['confirmation', 'password'].contains(k) ? c.text : c.text.trim(),
      ),
    );
    setState(() {
      saving = true;
      error = null;
    });
    try {
      if (register) {
        await api.post(
          'auth/register',
          body: {...fields, 'department_id': selected},
        );
        if (mounted) Navigator.pop(context, fields['email']);
      } else {
        if (asset) fields['category_id'] = selected!;
        final id = widget.row?['id'];
        final path = 'master/${widget.kind}' + (id == null ? '' : '/$id');
        if (photo != null) {
          await api.postMultipart(path, fields: fields, photoFile: photo);
        } else {
          await api.post(path, body: fields);
        }
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted)
        setState(() {
          saving = false;
          error = e.toString();
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = register
        ? 'Daftar Karyawan'
        : '${widget.row == null ? "Tambah" : "Edit"} ${titles[widget.kind]}';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (register)
                const Padding(
                  padding: EdgeInsets.only(bottom: 20),
                  child: Text('Gunakan email kerja dan pilih divisi Anda.'),
                ),
              field(
                'name',
                register
                    ? 'Nama lengkap'
                    : asset
                    ? 'Nama aset'
                    : 'Nama kategori',
                asset || register ? 120 : 100,
              ),
              if (register) field('email', 'Email', 150),
              if (asset) field('asset_code', 'Kode aset', 40),
              if (register || asset) ...[
                if (loading)
                  const LinearProgressIndicator()
                else if (options.isEmpty) ...[
                  Text(
                    register
                        ? 'Divisi belum tersedia.'
                        : 'Tambahkan kategori terlebih dahulu.',
                  ),
                  if (register)
                    TextButton(
                      onPressed: load,
                      child: const Text('Muat ulang'),
                    ),
                ] else
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: selected,
                    decoration: InputDecoration(
                      labelText: register ? 'Divisi' : 'Kategori',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: [
                      for (final d in options)
                        DropdownMenuItem(
                          value: d['id'].toString(),
                          child: Text(d['name'].toString()),
                        ),
                    ],
                    onChanged: saving ? null : (v) => selected = v,
                    validator: (v) => v == null ? 'Pilih salah satu' : null,
                  ),
                const SizedBox(height: 16),
              ],
              if (register) ...[
                field('password', 'Kata sandi', 72, secret: true),
                field(
                  'confirmation',
                  'Konfirmasi kata sandi',
                  72,
                  secret: true,
                ),
              ],
              if (asset) ...[
                field('location', 'Lokasi (opsional)', 120, optional: true),
                if (photo != null) Image.file(photo!, height: 160),
                OutlinedButton.icon(
                  onPressed: saving
                      ? null
                      : () async {
                          final picked = await PhotoPickerFlow.openSourceSheet(
                            context,
                            title: 'Foto aset',
                          );
                          if (mounted && picked?.file != null)
                            setState(() => photo = picked!.file);
                        },
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(
                    photo == null && widget.row?['asset_photo'] == null
                        ? 'Tambah foto aset'
                        : 'Ganti foto aset',
                  ),
                ),
              ],
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 12),
              PrimaryGradientButton(
                label: register ? 'Daftar sebagai Karyawan' : 'Simpan',
                loading: saving,
                onPressed: (register || asset) && options.isEmpty ? null : save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
