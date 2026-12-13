import '../repositories/content_repository.dart';

class GetModuleUseCase {
  final ContentRepository repository;

  GetModuleUseCase({required this.repository});

  Future<List<dynamic>> call(String moduleId) async {
    return await repository.getModuleContent(moduleId);
  }
}
