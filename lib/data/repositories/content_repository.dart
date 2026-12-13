import 'package:isar/isar.dart';
import '../sources/local_content.dart';

class ContentRepository {
  final Isar isar;

  ContentRepository({required this.isar});

  Future<List<ContentItem>> getModuleContent(String moduleId) async {
    return await isar.contentItems
        .filter()
        .moduleIdEqualTo(moduleId)
        .findAll();
  }

  Future<List<ContentItem>> getBookmarked() async {
    return await isar.contentItems
        .filter()
        .isBookmarkedEqualTo(true)
        .findAll();
  }

  Future<void> bookmarkItem(int id) async {
    final item = await isar.contentItems.get(id);
    if (item != null) {
      item.isBookmarked = true;
      await isar.writeTxn(() => isar.contentItems.put(item));
    }
  }
}
