import 'package:http_interop/http_interop.dart';
import 'package:json_api/document.dart';
import 'package:json_api/query.dart';
import 'package:json_api/routing.dart';
import 'package:json_api/server.dart';
import 'package:json_api/src/nullable.dart';

import 'relationship_node.dart';
import 'repository.dart';

class RepositoryController(final Repository repo, final IdGenerator getId) implements Controller {
  final design = StandardUriDesign.pathOnly;

  @override
  Future<Response> fetchCollection(Request request, CollectionTarget target) async {
    final resources = await _fetchAll(target.type).toList();
    final doc = await _collectionDocument(request, resources);
    return ok(doc..links['self'] = Link(design.uri(target)));
  }

  @override
  Future<Response> fetchResource(Request request, ResourceTarget target) async {
    final resource = await _fetchLinkedResource(target.type, target.id);
    final doc = await _resourceDocument(request, resource);
    return ok(doc..links['self'] = Link(design.uri(target)));
  }

  @override
  Future<Response> createResource(Request request, Target target, NewResource newResource) async {
    final res = newResource.toResource(getId);
    await repo.persist(res.type, Model(res.id)..setFrom(ModelProps.fromResource(res)));
    if (newResource.id != null) {
      return noContent();
    }
    final ref = Reference.of(res.toIdentifier());
    final type = ref.type;
    final id = ref.id;
    final self = Link(design.uri(ResourceTarget(type, id)));
    final resource = (await _fetchResource(ref.type, ref.id))..links['self'] = self;
    return created(
      (await _resourceDocument(request, resource))..links['self'] = self,
      self.uri.toString(),
    );
  }

  @override
  Future<Response> addMany(Request request, RelationshipTarget target, ToMany rel) async {
    final refs = await repo.addMany(target.type, target.id, target.relationship, rel).toList();
    return _relationshipResponse(request, target, ToMany(refs));
  }

  @override
  Future<Response> deleteResource(Request request, ResourceTarget target) async {
    await repo.delete(target.type, target.id);
    return noContent();
  }

  @override
  Future<Response> updateResource(Request request, ResourceTarget target, Resource res) async {
    await repo.update(target.type, target.id, ModelProps.fromResource(res));
    return noContent();
  }

  @override
  Future<Response> replaceRelationship(
    Request request,
    RelationshipTarget target,
    Relationship rel,
  ) async {
    if (rel is ToOne) {
      final ref = rel.identifier;
      await repo.replaceOne(target.type, target.id, target.relationship, ref);
      return _relationshipResponse(request, target, ToOne(ref));
    }
    if (rel is ToMany) {
      final ids = await repo.replaceMany(target.type, target.id, target.relationship, rel).toList();
      return _relationshipResponse(request, target, ToMany(ids));
    }
    throw FormatException('Incomplete relationship');
  }

  @override
  Future<Response> deleteMany(Request request, RelationshipTarget target, ToMany rel) async {
    final ids = await repo.deleteMany(target.type, target.id, target.relationship, rel).toList();
    return _relationshipResponse(request, target, ToMany(ids));
  }

  @override
  Future<Response> fetchRelationship(Request request, RelationshipTarget target) async {
    final resource = await _fetchResource(target.type, target.id);
    final rel =
        resource.relationships[target.relationship] ??
        (throw RelationshipNotFound(target.type, target.id, target.relationship));
    return _relationshipResponse(request, target, rel);
  }

  @override
  Future<Response> fetchRelated(Request request, RelatedTarget target) async {
    final model = await repo.fetch(target.type, target.id);
    if (model.one.containsKey(target.relationship)) {
      final related = await nullable(_fetchRelatedResource)(model.one[target.relationship]);
      return ok(await _resourceDocument(request, related));
    }
    if (model.many.containsKey(target.relationship)) {
      final many = model.many[target.relationship] ?? {};
      final resources = await _fetchRelatedCollection(many).toList();
      return ok(await _collectionDocument(request, resources));
    }
    throw RelationshipNotFound(target.type, target.id, target.relationship);
  }

  Future<OutboundDataDocument> _resourceDocument(Request request, Resource? resource) async {
    final include = Include.fromUri(request.uri);
    if (include == null) return OutboundDataDocument.resource(resource);
    final doc = CompoundDocument.resource(resource);
    if (resource != null) await _include(doc, [resource], include);
    return doc;
  }

  Future<OutboundDataDocument> _collectionDocument(
    Request request,
    List<Resource> resources,
  ) async {
    final include = Include.fromUri(request.uri);
    if (include == null) return OutboundDataDocument.collection(resources);
    final doc = CompoundDocument.collection(resources);
    await _include(doc, resources, include);
    return doc;
  }

  Future<Response> _relationshipResponse(
    Request request,
    RelationshipTarget target,
    Relationship rel,
  ) async {
    final include = Include.fromUri(request.uri);
    final doc = switch (rel) {
      ToOne() => include == null ? OutboundDataDocument.one(rel) : CompoundDocument.one(rel),
      ToMany() => include == null ? OutboundDataDocument.many(rel) : CompoundDocument.many(rel),
      _ => throw FormatException('Incomplete relationship'),
    };
    if (doc is CompoundDocument && include != null && include.isNotEmpty) {
      // Only the targeted relationship links the primary data to included resources.
      final parent = Resource(target.type, target.id)..relationships[target.relationship] = rel;
      await _include(doc, [parent], include);
    }
    return ok(doc);
  }

  Future<void> _include(CompoundDocument doc, Iterable<Resource> resources, Include include) async {
    final forest = RelationshipNode.forest(include);
    for (final resource in resources) {
      await for (final related in _getAllRelated(resource, forest)) {
        doc.included.add(related);
      }
    }
  }

  /// Returns a stream of related resources recursively
  Stream<Resource> _getAllRelated(Resource resource, Iterable<RelationshipNode> nodes) async* {
    for (final node in nodes) {
      await for (final r in _getRelated(resource, node.name)) {
        yield r;
        yield* _getAllRelated(r, node.children);
      }
    }
  }

  /// Returns a stream of related resources
  Stream<Resource> _getRelated(Resource resource, String relationship) async* {
    for (final rel
        in resource.relationships[relationship] ??
            (throw RelationshipNotFound(resource.type, resource.id, relationship))) {
      yield await _fetchLinkedResource(rel.type, rel.id);
    }
  }

  /// Fetches and builds a resource object with a "self" link
  Future<Resource> _fetchLinkedResource(String type, String id) async {
    return (await _fetchResource(type, id))
      ..links['self'] = Link(design.uri(ResourceTarget(type, id)));
  }

  Stream<Resource> _fetchAll(String type) =>
      repo.fetchCollection(type).map((model) => model.toResource(type));

  /// Fetches and builds a resource object
  Future<Resource> _fetchResource(String type, String id) async {
    return (await repo.fetch(type, id)).toResource(type);
  }

  Future<Resource?> _fetchRelatedResource(Reference ref) {
    return _fetchLinkedResource(ref.type, ref.id);
  }

  Stream<Resource> _fetchRelatedCollection(Iterable<Reference> refs) async* {
    for (final ref in refs) {
      final r = await _fetchRelatedResource(ref);
      if (r != null) yield r;
    }
  }
}

typedef IdGenerator = String Function();
