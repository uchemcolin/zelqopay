// Device smoke: login against the local API, persist the token, then sign out.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zelqopay/api/client.dart';

/// Runs the local API login smoke on the current Flutter runner.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('local API login works from this Apple runner', (tester) async {
    final api = ApiClient();
    // Uses the seeded demo account. Password stays in the request body, not in comments.
    final result = await api.post('/auth/login', {
      'login': 'ada@zelqopay.test',
      'password': 'password',
      'device': 'apple-smoke',
    });
    expect(result['token'], isNotEmpty);
    expect(result['user']['email'], 'ada@zelqopay.test');
    // Token is written to secure storage, then cleared after the assertion.
    await api.saveSession(result);
    expect(await api.signedIn, isTrue);
    await api.logout();
  });
}
