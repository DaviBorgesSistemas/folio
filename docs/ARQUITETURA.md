# Arquitetura do Folio

Resumo de como o app é montado. As decisões por trás estão em [docs/adr/](adr/README.md). O diagnóstico completo, com notas e problemas, está em [ARCHITECTURAL_REVIEW.md](ARCHITECTURAL_REVIEW.md).

## Visão geral

- App Flutter para Android, sem backend e sem rede.
- Estado com `ValueNotifier` e controllers manuais. Dependências por `get_it` (`lib/core/di/service_locator.dart`).
- Código por feature em `lib/features/`, com `data/`, `domain/` e `presentation/` quando necessário.

## Camadas

```mermaid
flowchart TD
  UI[presentation: telas e widgets] --> FC[Controllers / ValueNotifier]
  UI --> DI[(get_it)]
  FC --> UC[domain: casos de uso]
  UC --> IF[(domain: interfaces de repositório)]
  DI --> IF
  IF -. implementada por .-> IMPL[data: repositórios e datasources]
  IMPL --> FS[(Sistema de arquivos)]
  IMPL --> SP[(shared_preferences)]
  IMPL --> MS[canal nativo MediaSync: avisa o MediaStore]
```

Hoje há desvios desse desenho (telas que chamam `data` direto; `domain`, `data` e `shared` já não importam `presentation`). Fora das camadas, `core/logging/app_log.dart` registra erros em `folio.log` e `core/platform/` guarda os canais nativos (`SecureScreen`, `MediaSync`). Eles estão listados em ARQ-001 na revisão arquitetural.

## Features

| Feature | Papel |
|---|---|
| `folders` | Lista de pastas, capas, busca, ordenação, controller da tela inicial |
| `folder_images` | Grade de uma pasta, seleção, mover, copiar, colagem |
| `viewer` | Visualizador de imagem e vídeo, zoom, slideshow |
| `editor` | Edição de imagem (cortar, filtros, ajustes, desenho, texto) |
| `favorites` | Favoritos, guardados em `shared_preferences` |
| `trash` | Lixeira própria (ADR 0003) |
| `vault` | Cofre com PIN e biometria (ADR 0004) |
| `read_device` | Varredura do aparelho (ADR 0002) |
| `permission` | Fluxo de permissão de arquivos |
| `settings` | Tema, vídeo automático, mídia do WhatsApp, mover para a Lixeira |
| `onboarding`, `welcome`, `splash` | Primeira execução e abertura |

## Onde cada dado fica

| Dado | Local |
|---|---|
| Favoritos, álbuns criados, PIN (hash e sal), definições | `shared_preferences` |
| Lixeira | `/storage/emulated/0/.FolioTrash` (caminho fixo) |
| Cofre | `<armazenamento privado do app>/vault` |
| Cache de miniaturas | `<diretório temporário>/folio_thumbs` |
| Cache da lista de pastas | memória, perdido ao fechar o app |

## Fluxo de abertura

1. `main` registra as dependências (`setupLocator`) e abre o `FolioApp`.
2. A splash consulta `OnboardingRepository.isCompleted()` e abre `FoldersScreen` (onboarding concluído) ou `WelcomeScreen`.
3. `FoldersScreen` pede a varredura ao `FoldersController`, que usa `ScanDevice` e o `DeviceRepository`. Se a permissão de arquivos não está concedida, a tela troca para `PermissionAccessScreen`.
4. `FoldersController` expõe a lista e a tela de pastas a desenha.

## Tema

`AppColors` (estático) + `buildTheme` + `AppBackground`. Na troca de tema, `app.dart` força o rebuild de toda a árvore. Ver ADR 0005.

## Como evoluir

Prioridades da análise para esta área: injetar dependências por construtor (ARQ-002), corrigir as violações de camada (ARQ-001), migrar o tema para `ThemeExtension` (ARQ-003) e, a longo prazo, ler pelo MediaStore (ARQ-005). A ordem completa está em [PONTUACAO_E_PENDENCIAS.md](PONTUACAO_E_PENDENCIAS.md).
