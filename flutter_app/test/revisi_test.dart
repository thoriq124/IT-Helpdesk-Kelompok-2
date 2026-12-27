import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_helpdesk_app/models/models.dart';
import 'package:it_helpdesk_app/widgets/floating_capsule_nav.dart';

void main() {
  test('Tugas dan riwayat mengikuti status API', () {
    TicketItem item(String state, {String status = 'Menunggu'}) =>
        TicketItem.fromJson({
          'id': 4,
          'ticket_number': '#HD-0244',
          'title': 'Printer rusak',
          'reporter_name': 'Raka',
          'assignment_state': state,
          'status': status,
          'history_status': 'Dialihkan'
        });
    final t = item('assigned_pending');
    expect(t.taskLabel, 'Tugas Baru');
    for (final q in ['0244', ' PRINTER ', 'raka']) {
      expect(t.matchesSearch(q), isTrue);
    }
    expect(t.matchesSearch('monitor'), isFalse);
    for (final s in ['confirmed', 'in_progress', 'reassignment_requested']) {
      expect(item(s).taskLabel, 'Diproses');
    }
    final done = item('completed', status: 'Selesai');
    expect(done.taskLabel, 'Selesai');
    expect(done.historyStatus, 'Dialihkan');
  });
  testWidgets('Navigasi cepat di layar sempit', (tester) async {
    for (final w in [320.0, 390.0]) {
      String tab = 'history';
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Center(
                  child: SizedBox(
                      width: w,
                      child: StatefulBuilder(
                          builder: (context, setState) => TechnicianNav(
                              activeId: tab,
                              onSelect: (id) => setState(() => tab = id),
                              newCount: 12)))))));
      for (final icon in [
        Icons.person_outline_rounded,
        Icons.assignment_outlined,
        Icons.home_rounded,
        Icons.history_rounded,
        Icons.person_outline_rounded
      ]) {
        await tester.tap(find.byIcon(icon));
        await tester.pump();
        for (int i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          expect(tester.takeException(), isNull);
        }
      }
      await tester.pumpAndSettle();
      expect(tab, 'profile');
    }
  });
}
