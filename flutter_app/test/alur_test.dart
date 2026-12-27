import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:it_helpdesk_app/models/models.dart';
import 'package:it_helpdesk_app/providers/app_provider.dart';
import 'package:it_helpdesk_app/services/api_service.dart';
import 'package:it_helpdesk_app/screens/teknisi_shell.dart';
import 'package:it_helpdesk_app/screens/karyawan_shell.dart';

Map<String, dynamic> sample(int id, String state, {String? history}) => {
      'id': id,
      'ticket_number': 'HD-$id',
      'title': 'Perangkat $id',
      'technician_id': 2,
      'assignment_state': state,
      'history_status': history,
      'status': state == 'completed' ? 'Selesai' : 'Menunggu'
    };

class FakeApi extends ApiService {
  @override
  Future<Map<String, dynamic>> get(String path,
          {Map<String, String>? query}) async =>
      {
        'data': {'ticket': sample(1, 'assigned_pending')}
      };
}

class Demo extends AppProvider {
  Demo() : super(api: FakeApi());
  @override
  Future<void> refreshDashboard({bool silent = false}) async {}
  @override
  Future<void> refreshMetaOptions() async {}
}

void main() {
  for (final tech in [true, false]) {
    testWidgets(
        tech ? 'Filter teknisi, riwayat dan detail' : 'Navigasi karyawan',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = Demo()
        ..currentUser = AppUser.fromJson(
            {'id': 2, 'name': 'Dimas', 'role': tech ? 'teknisi' : 'karyawan'})
        ..tickets = [
          sample(1, 'assigned_pending'),
          sample(2, 'in_progress'),
          sample(3, 'completed')
        ].map(TicketItem.fromJson).toList()
        ..workHistory = [
          sample(3, 'completed', history: 'Selesai'),
          sample(4, 'completed', history: 'Dialihkan')
        ].map(TicketItem.fromJson).toList();
      await tester.pumpWidget(ChangeNotifierProvider<AppProvider>.value(
          value: app,
          child: MaterialApp(
              home: tech ? const TeknisiShell() : const KaryawanShell())));
      Future<void> tap(Finder f) async {
        await tester.tap(f.first);
        await tester.pumpAndSettle();
      }

      if (!tech) {
        await tap(find.byIcon(Icons.confirmation_number_outlined).last);
        expect(find.text('Daftar Tiket Saya'), findsOneWidget);
        expect(find.byIcon(Icons.add_rounded), findsOneWidget);
        return;
      }
      await tap(find.byIcon(Icons.assignment_outlined));
      Future<void> check(String label, List<int> ids) async {
        await tap(find.widgetWithText(TextButton, label));
        for (int i = 1; i <= 4; i++) {
          expect(find.text('HD-$i'),
              ids.contains(i) ? findsOneWidget : findsNothing);
        }
      }

      await check('Tugas Baru', [1]);
      await check('Ditangani', [2]);
      await check('Selesai', [3]);
      await check('Semua', [1, 2, 3]);
      await tap(find.byIcon(Icons.history_rounded));
      await check('Dialihkan', [4]);
      await check('Selesai', [3]);
      await check('Semua', [3, 4]);
      await tester.enterText(find.byType(TextField), 'hd-4');
      await tester.pumpAndSettle();
      expect(find.text('HD-3'), findsNothing);
      expect(find.text('HD-4'), findsOneWidget);
      await tap(find.byIcon(Icons.assignment_outlined));
      await tap(find.text('HD-1'));
      for (final s in [
        'Konfirmasi Penugasan',
        'Timeline Status',
        'Ajukan Pengalihan'
      ]) {
        expect(find.text(s), findsOneWidget);
      }
    });
  }
}
