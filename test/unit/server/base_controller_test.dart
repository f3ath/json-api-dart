import 'package:http_interop/http_interop.dart';
import 'package:json_api/document.dart';
import 'package:json_api/routing.dart';
import 'package:json_api/src/server/base_controller.dart';
import 'package:test/test.dart';

void main() {
  final request = Request('GET', Uri.parse('/books'), .empty(), .new());
  const collection = CollectionTarget('books');
  const resource = ResourceTarget('books', '42');
  const related = RelatedTarget('books', '42', 'authors');
  const relationship = RelationshipTarget('books', '42', 'authors');
  final authors = ToMany([]);

  group('BaseController', () {
    test('throws UnimplementedError by default', () {
      final controller = BaseController();
      expect(() => controller.fetchCollection(request, collection), throwsUnimplementedError);
    });

    test('each action calls the supplied default response once', () async {
      final response = Response(405, .empty(), .new());
      final controller = BaseController(
        defaultResponse: expectAsync0(() async => response, count: 10),
      );

      expect(await controller.fetchCollection(request, collection), same(response));
      expect(await controller.createResource(request, collection, .new('books')), same(response));
      expect(await controller.fetchResource(request, resource), same(response));
      expect(
        await controller.updateResource(request, resource, .new('books', '42')),
        same(response),
      );
      expect(await controller.deleteResource(request, resource), same(response));
      expect(await controller.fetchRelated(request, related), same(response));
      expect(await controller.fetchRelationship(request, relationship), same(response));
      expect(await controller.replaceRelationship(request, relationship, authors), same(response));
      expect(await controller.addMany(request, relationship, authors), same(response));
      expect(await controller.deleteMany(request, relationship, authors), same(response));
    });
  });
}
