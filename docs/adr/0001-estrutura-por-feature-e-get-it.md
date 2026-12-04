# ADR 0001 — Estrutura por feature, `get_it` e `ValueNotifier`

**Status:** Aceita, com violações de camada a corrigir (ARQ-001, ARQ-002).

## Contexto

O app é pequeno (cerca de 87 arquivos Dart) e feito por uma pessoa. Precisa de uma organização que deixe achar o código de cada funcionalidade e que dê para evoluir sem um framework de estado pesado. O motivo original da escolha não está registrado; o que segue é o que o código mostra.

## Decisão

- Código em `lib/features/<feature>/`, com `data/`, `domain/` e `presentation/` onde a feature precisa.
- `lib/core/` guarda o que é transversal (tema, DI, navegação) e `lib/shared/` o que várias features reutilizam.
- Dependências registradas uma vez em `lib/core/di/service_locator.dart` com `get_it`. Interfaces ficam em `domain/`, implementações em `data/`.
- Estado de tela com `ValueNotifier` e controllers escritos à mão, sem pacote de gerenciamento de estado.

## Consequências

- Fácil de navegar e sem dependência de framework de estado.
- A arquitetura em camadas é parcial: `domain/` é fino (`ScanDevice` só repassa) e várias telas falam direto com `data` (ARQ-001).
- As telas chamam `getIt<...>()` diretamente (27 chamadas em 15 arquivos). Isso esconde dependências e dificulta teste de widget (ARQ-002).
- Se o app crescer, a evolução prevista é injetar dependências por construtor e mover operações de arquivo para casos de uso.
