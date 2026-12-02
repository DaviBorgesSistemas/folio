/// Guarda se o usuário já passou pela apresentação (boas-vindas, permissão e
/// leitura inicial). Depois disso, o app abre direto nas pastas.
abstract class OnboardingRepository {
  Future<bool> isCompleted();

  Future<void> complete();
}
