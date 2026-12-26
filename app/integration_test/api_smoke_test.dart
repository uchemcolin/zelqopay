import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zelqopay/api/client.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('local API login works from this Apple runner', (tester) async {
    final api = ApiClient();
    final result = await api.post('/auth/login', {
      'login': 'ada@zelqopay.test',
      'password': 'password',
      'device': 'apple-smoke',
    });
    expect(result['token'], isNotEmpty);
    expect(result['user']['email'], 'ada@zelqopay.test');
    await api.saveSession(result);
    expect(await api.signedIn, isTrue);
    await api.logout();
  });
}
