import 'dart:collection';

import 'package:json_api/src/query/query_encodable.dart';

/// Query parameter defining inclusion of related resources.
/// @see https://jsonapi.org/format/#fetching-includes
/// Example:
/// ```dart
/// Include(['comments', 'comments.author']);
/// ```
class Include([Iterable<String> resources = const []])
    with IterableMixin<String>
    implements QueryEncodable {
  this {
    _.addAll(resources);
  }

  static Include? fromUri(Uri uri) => switch (uri.queryParametersAll) {
    {'include': final list} => Include(
      list.where((it) => it.isNotEmpty).expand((it) => it.split(',')),
    ),
    _ => null,
  };

  final _ = <String>[];

  /// Converts to a map of query parameters
  @override
  Map<String, List<String>> toQuery() => {
    if (isNotEmpty) 'include': [join(',')],
  };

  @override
  Iterator<String> get iterator => _.iterator;

  @override
  int get length => _.length;
}
