import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/content_repository.dart';
import '../domain/use_cases/get_module_use_case.dart';
import '../data/sources/local_content.dart';

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  // W rzeczywistej aplikacji: inicjalizacja Isar
  // Dla MVP: symulacja lokalnej bazy z plikami JSON
  throw UnimplementedError('Isar database initialization required');
});

final getModuleUseCaseProvider = Provider<GetModuleUseCase>((ref) {
  return GetModuleUseCase(repository: ref.watch(contentRepositoryProvider));
});
