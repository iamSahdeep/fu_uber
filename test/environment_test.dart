import 'package:flutter_test/flutter_test.dart';
import 'package:fu_uber/Core/config/environment.dart';

void main() {
  test('production endpoints use encrypted transports', () {
    expect(Uri.parse(Environment.restBaseUrl).scheme, 'https');
    expect(Uri.parse(Environment.taxiWebSocketUrl).scheme, 'wss');
    expect(Environment.restBaseUrl, isNot(contains('147.182.160.81')));
    expect(Environment.taxiWebSocketUrl, isNot(contains(':3000')));
  });
}
