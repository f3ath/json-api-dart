import 'package:http_interop/http_interop.dart';

class BearerAuth({var String? token}) {
  Handler wrap(Handler inner) => (request) {
    final t = token;
    if (t != null) {
      final bearer = 'Bearer $t';
      request.headers.update('Authorization', (val) => [...val, bearer], ifAbsent: () => [bearer]);
    }
    return inner(request);
  };
}
