import 'package:http_interop/http_interop.dart';
import 'package:json_api/document.dart';
import 'package:json_api/routing.dart';
import 'package:json_api/server.dart';

base class BaseController({
  final Future<Response> Function() defaultResponse = _throwUnimplementedError,
}) implements Controller {
  @override
  Future<Response> addMany(Request request, RelationshipTarget target, ToMany rel) =>
      defaultResponse();

  @override
  Future<Response> createResource(
    Request request,
    CollectionTarget target,
    NewResource newResource,
  ) => defaultResponse();

  @override
  Future<Response> deleteMany(Request request, RelationshipTarget target, ToMany rel) =>
      defaultResponse();

  @override
  Future<Response> deleteResource(Request request, ResourceTarget target) => defaultResponse();

  @override
  Future<Response> fetchCollection(Request request, CollectionTarget target) => defaultResponse();

  @override
  Future<Response> fetchRelated(Request request, RelatedTarget target) => defaultResponse();

  @override
  Future<Response> fetchRelationship(Request rq, RelationshipTarget target) => defaultResponse();

  @override
  Future<Response> fetchResource(Request request, ResourceTarget target) => defaultResponse();
  @override
  Future<Response> replaceRelationship(
    Request request,
    RelationshipTarget target,
    Relationship rel,
  ) => defaultResponse();

  @override
  Future<Response> updateResource(Request request, ResourceTarget target, Resource resource) =>
      defaultResponse();
}

Future<Response> _throwUnimplementedError() {
  throw UnimplementedError();
}
