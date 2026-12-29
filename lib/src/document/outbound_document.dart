import 'package:json_api/document.dart';

/// A sever-to-client document.
class OutboundDocument() implements JsonEncodable {
  /// The document "meta" object.
  final meta = <String, Object?>{};

  @override
  Map<String, Object?> toJson() => {'meta': meta};
}

/// A sever-to-client document with errors.
class OutboundErrorDocument(Iterable<ErrorObject> errors) extends OutboundDocument {
  this {
    this.errors.addAll(errors);
  }

  /// The list of errors.
  final errors = <ErrorObject>[];

  @override
  Map<String, Object> toJson() => {'errors': errors, if (meta.isNotEmpty) 'meta': meta};
}

/// A sever-to-client document with data.
class OutboundDataDocument extends OutboundDocument {
  /// Creates an instance of a document containing a single resource as the primary data.
  new resource(Resource? this.data);

  /// Creates an instance of a document containing a single to-be-created resource as the primary data. Used only in client-to-server requests.
  new newResource(NewResource this.data);

  /// Creates an instance of a document containing a collection of resources as the primary data.
  new collection(Iterable<Resource> collection) : data = collection.toList();

  /// Creates an instance of a document containing a to-one relationship.
  new one(ToOne one) : data = one.identifier {
    meta.addAll(one.meta);
    links.addAll(one.links);
  }

  /// Creates an instance of a document containing a to-many relationship.
  new many(ToMany many) : data = many.toList() {
    meta.addAll(many.meta);
    links.addAll(many.links);
  }

  /// Document data.
  final Object? data;

  /// Links related to the primary data.
  final links = <String, Link>{};

  @override
  Map<String, Object?> toJson() => {
    'data': data,
    if (links.isNotEmpty) 'links': links,
    if (meta.isNotEmpty) 'meta': meta,
  };
}

/// A response that always serializes [included], even when it is empty.
class CompoundDocument extends OutboundDataDocument {
  new resource(super.data) : super.resource();

  new collection(super.collection) : super.collection();

  new one(super.one) : super.one();

  new many(super.many) : super.many();

  /// A list of included resources.
  final included = <Resource>[];

  @override
  Map<String, Object?> toJson() => super.toJson()..['included'] = included;
}
