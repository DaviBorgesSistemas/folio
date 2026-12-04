/// Guarda se o usuário já passou pelas boas-vindas.
abstract class OnboardingRepository {
  /// `false` na primeira execução.
  Future<bool> isCompleted();

  /// Marca as boas-vindas como concluídas.
  Future<void> complete();
}
