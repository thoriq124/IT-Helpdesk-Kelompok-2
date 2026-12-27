import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_helpdesk_app/config/api_config.dart';
import 'package:it_helpdesk_app/utils/photo_validator.dart';
import 'package:it_helpdesk_app/widgets/dashboard_widgets.dart';

void main() {
  group('ApiConfig', () {
    test('builds normalized endpoint URI', () {
      final uri = ApiConfig.endpoint('tickets/12', {'status': 'Menunggu'});
      expect(uri.path.endsWith('/tickets/12'), isTrue);
      expect(uri.queryParameters['status'], 'Menunggu');
    });

    test('builds protected image URL with token query parameter', () {
      final url = ApiConfig.protectedImageUrl('/files/sample.jpg', 'abc123');
      expect(url, isNotNull);
      expect(url!.contains('token=abc123'), isTrue);
    });
  });

  group('PhotoValidator', () {
    test('formats byte sizes cleanly', () {
      expect(PhotoValidator.formatSize(512), '1 KB');
      expect(PhotoValidator.formatSize(2048), '2 KB');
      expect(PhotoValidator.formatSize(2 * 1024 * 1024), '2,0 MB');
    });
  });

  group('SummaryGrid widget', () {
    testWidgets('renders 4 summary cards and triggers selection callback',
        (tester) async {
      String selected = 'total';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SummaryGrid(
              title: 'Ringkasan tugas',
              activeId: selected,
              onSelect: (id) => selected = id,
              items: const [
                SummaryCardSpec(
                  id: 'total',
                  label: 'Total penugasan',
                  count: 5,
                  icon: Icons.confirmation_number_outlined,
                  tone: SummaryTone.total,
                ),
                SummaryCardSpec(
                  id: 'new',
                  label: 'Tugas baru',
                  count: 2,
                  icon: Icons.schedule_rounded,
                  tone: SummaryTone.waiting,
                ),
                SummaryCardSpec(
                  id: 'process',
                  label: 'Sedang diproses',
                  count: 1,
                  icon: Icons.autorenew_rounded,
                  tone: SummaryTone.progress,
                ),
                SummaryCardSpec(
                  id: 'done',
                  label: 'Selesai',
                  count: 2,
                  icon: Icons.check_circle_outline_rounded,
                  tone: SummaryTone.done,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Ringkasan tugas'), findsOneWidget);
      expect(find.text('Tugas baru'), findsOneWidget);
      expect(find.text('02'), findsNWidgets(2));

      await tester.tap(find.text('Tugas baru'));
      await tester.pump();
      expect(selected, 'new');
    });
  });
}
