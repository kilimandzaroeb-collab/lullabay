import 'package:isar/isar.dart';

part 'local_content.g.dart';

@Collection()
class ContentItem {
  Id id = Isar.autoIncrement;

  @Index()
  String moduleId; // np. pregnancy, sleep, nutrition

  String title;
  String body;
  List<String> tags;
  String sourceReference; // odniesienie do książki z folderu books/
  bool isBookmarked;

  ContentItem({
    required this.moduleId,
    required this.title,
    required this.body,
    required this.tags,
    required this.sourceReference,
    this.isBookmarked = false,
  });
}
