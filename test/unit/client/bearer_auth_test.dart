import 'package:http_interop/http_interop.dart';
import 'package:json_api/src/client/bearer_auth.dart';
import 'package:test/test.dart';

import 'mock_handler.dart';
import 'response.dart' as mock;

void main() {
  Request request() => Request('GET', Uri.parse('/books'), Body.empty(), Headers());

  group('BearerAuth.wrap', () {
    late MockHandler inner;

    setUp(() {
      inner = MockHandler()..response = mock.noContent();
    });

    test('forwards the request without authorization when no token is set', () async {
      final handle = BearerAuth().wrap(inner.handle);
      final original = request();

      expect(await handle(original), same(inner.response));
      expect(inner.request, same(original));
      expect(inner.request.headers, isNot(contains('Authorization')));
    });

    test('appends the bearer token to existing authorization values', () async {
      final handle = BearerAuth(token: 'abc').wrap(inner.handle);
      final original = request()..headers['Authorization'] = ['Basic xyz'];

      await handle(original);

      expect(inner.request.headers['Authorization'], ['Basic xyz', 'Bearer abc']);
    });

    test('uses the current token on each request', () async {
      final auth = BearerAuth(token: 'first');
      final handle = auth.wrap(inner.handle);

      await handle(request());
      expect(inner.request.headers['Authorization'], ['Bearer first']);

      auth.token = 'second';
      await handle(request());
      expect(inner.request.headers['Authorization'], ['Bearer second']);

      auth.token = null;
      await handle(request());
      expect(inner.request.headers, isNot(contains('Authorization')));
    });
  });
}
