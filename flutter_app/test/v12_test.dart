import 'package:flutter_test/flutter_test.dart';
import 'package:it_helpdesk_app/models/models.dart';
import 'package:it_helpdesk_app/providers/app_provider.dart';
import 'package:it_helpdesk_app/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestApi extends ApiService {
  final int status;
  TestApi(this.status);
  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) async {
    if (status != 200) throw ApiException('Tidak terhubung', status);
    return {
      'data': {
        'user': {'id': 42, 'role': 'karyawan'},
        'categories': [],
        'devices': [],
        'technicians': [],
      },
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Nama status dan verifikasi admin', () {
    expect(ticketLabel('Menunggu'), 'Dibuka');
    expect(ticketLabel('Diproses'), 'Ditangani');
    final t = TicketItem.fromJson({
      'id': 1,
      'status': 'Diproses',
      'assignment_state': 'completed',
    });
    expect(t.awaitingApproval, isTrue);
    expect(t.inProgress, isTrue);
  });
  for (final code in [200, 401, 503]) {
    test('Pemulihan sesi untuk HTTP $code', () async {
      SharedPreferences.setMockInitialValues({'auth_token_v1': 'uji'});
      final app = AppProvider(api: TestApi(code));
      addTearDown(app.dispose);
      await app.initialize();
      expect(app.currentUser?.id, code == 200 ? 42 : null);
      expect(
        (await SharedPreferences.getInstance()).getString('auth_token_v1'),
        code == 401 ? null : 'uji',
      );
    });
  }
}
