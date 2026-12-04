# Análise Arquitetural — folio

> **Instantâneo de 2026-12-04.** Este relatório descreve o projeto na data da análise e não é atualizado. O status atual de cada item está em [TECH_DEBT_REGISTER.md](TECH_DEBT_REGISTER.md).

| Campo | Valor |
|-------|-------|
| Projeto | folio (app Flutter, Android) |
| Data da análise | 2026-12-04 |
| Versão do documento | 1.0 |
| Commit de referência | `e55ff38` (master) + working tree com `test/*.dart` deletados e `docs/_evidence/` não rastreado |
| Fonte de evidência quantitativa | `docs/_evidence/2026-12-04_155409/` (`pub-outdated.json` OK; cobertura PULADA) |

> Este é o relatório-fonte. `SECURITY_REPORT.md`, `TECH_DEBT_REGISTER.md`, `ACTION_PLAN.md`, `IMPROVEMENT_ROADMAP.md` e `EXECUTIVE_SUMMARY.md` são visões dos mesmos achados (IDs abaixo). Nenhum valor de segredo foi copiado; a busca por segredos (api key, secret, password, token, chaves privadas) em `lib/`, `android/app/`, scripts Gradle, `pubspec.yaml` e `*.md` retornou **0 ocorrências**.

## 1. Visão geral e stack

- **Produto:** galeria/gerenciador de fotos e vídeos local: lista pastas, visualizador (zoom, slideshow, vídeo), editor (cortar, filtros, ajustes, desenho, texto), colagem, favoritos, Lixeira própria, Cofre com PIN/biometria, exportar PDF/imprimir, compartilhar.
- **Stack:** Flutter (SDK `^3.9.2`), Dart, Android nativo mínimo (`MainActivity : FlutterFragmentActivity`). Sem iOS no repositório (nenhum `ios/Runner/Info.plist`). Sem backend, sem rede (nenhuma dependência HTTP; `INTERNET` só nos manifests debug/profile).
- **Estado/DI:** `ValueNotifier` + controllers manuais; `get_it` como service locator (`lib/core/di/service_locator.dart`).
- **Persistência:** `shared_preferences` (favoritos, álbuns criados, PIN hash/salt, settings), sistema de arquivos (`/storage/emulated/0/.FolioTrash`, `<appSupport>/vault`, cache em `systemTemp/folio_thumbs`).
- **Tamanho:** 87 arquivos Dart em `lib/`, ≈12,5 mil linhas (contagem de linhas, inclui brancas). 18 dependências diretas + 3 dev. **0 testes.**
- **Versão do app:** `1.0.0+1`; `description: "A new Flutter project."` (`pubspec.yaml:2,5`).

## 2. Diagrama de dependências (acoplamento observado)

Derivado dos `import`s lidos manualmente (ferramenta de grafo não executada). Setas tracejadas são violações de camada observadas.

```mermaid
flowchart TD
  subgraph UI[presentation]
    Screens[Screens: folders, folder_images, viewer, vault, trash, editor, settings]
    FC[FoldersController]
    Widgets[folder_menu.dart / dialogs]
  end
  subgraph Domain[domain]
    ScanDevice[ScanDevice usecase]
    Repos[(Repository interfaces)]
  end
  subgraph Data[data]
    DevRepo[DeviceRepositoryImpl]
    Scanner[device_scanner.dart]
    TrashImpl[TrashRepositoryImpl]
    VaultImpl[VaultRepositoryImpl]
    FavImpl[FavoritesRepositoryImpl]
    FileOps[image_file_operations.dart]
    Settings[AppSettings]
  end
  Shared[shared/media/media_image.dart]
  DI[(getIt service locator)]
  Theme[AppColors static mutable]

  Screens --> DI --> Repos
  FC --> ScanDevice --> Repos
  Repos -.impl.-> DevRepo & TrashImpl & VaultImpl & FavImpl
  DevRepo --> Scanner
  DevRepo --> Settings
  VaultImpl ==> TrashImpl
  Screens -.-> FileOps
  Screens -.-> Scanner
  FC -.-> Widgets
  Shared -.-> Scanner
  Screens --> Theme
  VaultImpl --> PM[photo_manager: 1 chamada]
  VaultImpl --> Prefs[(SharedPreferences: PIN hash+salt)]
  FavImpl --> Prefs
```

Acoplamentos relevantes: `FoldersController` (presentation) importa um widget (`folders_controller.dart:6` → `folder_menu.dart`); `vault_screen.dart:8` importa `device_scanner.dart` (data); `shared/media/media_image.dart:5` depende de uma feature (`read_device/data`); `VaultRepositoryImpl` depende da classe concreta `TrashRepositoryImpl` (`vault_repository_impl.dart:8`); telas chamam `moveImage/copyImage/renameImage` direto (`folder_images_screen.dart:297-298,381`).

## 3. Análise por eixo

### 3.1 Fundamentos — 6/10

**Bom:** separação por feature, repositórios com interface, composição de DI enxuta, controller com `dispose` completo (`folders_controller.dart:288-301`), convenções consistentes.

**Problemas:**
- **ARQ-001** — Camadas violadas (ver §2). A "Clean Architecture" é parcial: onde há `domain/` ele é fino (`ScanDevice` é um repasse de 11 linhas) e várias features (viewer, editor, vault UI) falam direto com `data`.
- **ARQ-002** — `getIt<...>()` é chamado em 27 pontos de 15 arquivos, incluindo `State` de telas (ex.: `vault_pin_screen.dart:23`, `vault_screen.dart:22,61`). Dependências ocultas impedem injeção em teste de widget.
- **ARQ-003** — Tema por estado global estático: `AppColors.setDark(...)` + `(context as Element).visitChildren(_markDirty)` (`app.dart:46-55`) reconstrói toda a árvore manualmente; as telas não leem cores do `Theme`.
- **ARQ-004** — `/storage/emulated/0` hardcoded (scanner, lixeira, cofre legado, `folderLocation`); só funciona no volume primário/usuário 0 e exclui iOS por construção. Cofre acoplado à implementação concreta da Lixeira.
- **ARQ-005** — O scanner varre recursivamente o filesystem (`device_scanner.dart:97-127`) em vez de consultar o MediaStore; `photo_manager` é usado apenas em `vault_repository_impl.dart:46`. É a causa de a app exigir `MANAGE_EXTERNAL_STORAGE` (SEC-004).
- **ARQ-006** — Só o Cofre avisa o MediaStore (`_forgetInMediaStore`, `vault_repository_impl.dart:42-48`); Lixeira, mover e renomear não, logo outras galerias podem listar itens inexistentes (único uso de `PhotoManager` em todo `lib/`).
- **DEBT-001** — Telas grandes: `folder_images_screen.dart` 834 linhas (22 métodos de estado/classe), `image_viewer_screen.dart` 717, `editor_panels.dart` 565, `folder_action_dialogs.dart` 542, `image_editor_screen.dart` 540. Complexidade ciclomática **não medida** (ferramenta não executada).
- **DEBT-002** — `TrashRepositoryImpl._readIndex` devolve `{}` em qualquer exceção (`trash_repository_impl.dart:27-34`) e `_writeIndex` regrava o JSON sem atomicidade (`:36-39`). Um índice corrompido ou lido durante escrita concorrente vira "vazio" e a próxima gravação o sobrescreve: arquivos do Cofre/Lixeira ficam no disco, mas a app deixa de listá-los.
- **DEBT-003** — Migração do cofre legado (`vault_repository_impl.dart:32-40`): `restore` pode renomear para `nome (1).ext` quando o caminho original está ocupado (`trash_repository_impl.dart:90,124-133`), mas em seguida `moveToTrash` usa `e.originalPath`, podendo mover o arquivo **errado**. Há também janela em que fotos "protegidas" ficam públicas na galeria entre `restore` e `moveToTrash`. O campo `_files` (`:54`) é código morto.
- **DEBT-004** — `moveImage` copia e apaga sem conferir tamanho nem limpar cópia parcial (`image_file_operations.dart:29-39`), ao contrário de `_move` da Lixeira; `_freePath` tem corrida check-then-act.
- **DEBT-005** — Dependências sem import em `lib/`: `pro_image_editor`, `image`, `photo_manager_image_provider`, `cupertino_icons` (o editor é próprio). `pro_image_editor` está 2 majors atrás (12.0.0 → 14.32.0) e `image` fixado exato em `4.8.0` (`pubspec.yaml:28`).
- **DEBT-006** — `FavoritesRepositoryImpl.list()` faz `File.exists` para cada favorito a cada chamada; `toggle` chama `list` duas vezes (`isFavorite` + `add/remove`) e o viewer chama `list` de novo (`image_viewer_screen.dart:173`): 3n I/O por toque. Favoritos são por caminho e `list()` poda os inexistentes (`favorites_repository_impl.dart:14-19`) → renomear/mover provavelmente perde o favorito (*requer verificação em dispositivo*).
- **DEBT-007** — Cache de miniaturas em `systemTemp/folio_thumbs` sem limite nem evicção, gravado em PNG (`media_image.dart:25,84`), formato pesado para fotos.
- **DEBT-008** — Lixeira sem retenção: busca por `retention|purge|expir|days` não encontrou política de esvaziamento automático; itens ocupam espaço indefinidamente em `.FolioTrash`.
- **DEBT-009** — Metadados de template: `applicationId` com `TODO` (`build.gradle.kts:23`), `description` genérica, `analysis_options.yaml` sem nenhuma regra adicional, `flutter_lints` 5.0.0 (6.0.0 disponível).

### 3.2 Segurança e Compliance — 4/10

Detalhe completo em `SECURITY_REPORT.md`.

- **SEC-001** PIN de 4 dígitos (`vault_pin_screen.dart:9`), `sha256("$salt:$pin")` de 1 iteração (`vault_repository_impl.dart:56-57`), hash+salt em `SharedPreferences` (XML em texto claro), `verifyPin` sem limite de tentativas/atraso (`:76-83`). Espaço de 10⁴ combinações: força bruta offline instantânea com acesso ao arquivo de prefs.
- **SEC-002** Cofre sem criptografia: proteção = diretório privado do app (`vault_repository_impl.dart:19-29`); `AndroidManifest.xml` não define `allowBackup` (padrão habilita backup automático, *comportamento por versão requer verificação*). Biometria é apenas portão de UI (`local_auth`, `vault_pin_screen.dart:49-58`), sem chave no Keystore.
- **SEC-003** Release assinado com chave debug (`build.gradle.kts:35-37`).
- **SEC-004** `MANAGE_EXTERNAL_STORAGE` (`AndroidManifest.xml:8`, `permission_repository_impl.dart:6`) e Lixeira em armazenamento compartilhado `/storage/emulated/0/.FolioTrash` (`trash_repository_impl.dart:12`), legível por outros apps com acesso total e via USB. Risco de política da Play Store (*requer verificação na declaração de "All files access"*).
- **SEC-005** Miniaturas do Cofre vão ao cache em disco em claro (`vault_screen.dart:214` usa `mediaImage` → `_DiskThumbnail`), sem purga ao bloquear/desbloquear.
- **SEC-006** Sem `FLAG_SECURE` (`MainActivity.kt` vazio) e sem observador de ciclo de vida no Cofre: conteúdo aparece em recentes/screenshots e o Cofre não re-bloqueia ao ir para segundo plano.
- **SEC-007** `_NameDialog._submit` rejeita `/` e `\`, mas aceita `.`/`..` e falha **sem feedback** (`folder_action_dialogs.dart:279-283`); `renameImage` não valida nada na camada de dados (`image_file_operations.dart:42-47`).
- **SEC-008** Supply chain: `pub outdated` não sinaliza advisory/descontinuação em nenhum pacote, mas não é scanner de CVE; muitos pacotes defasados (§3.5).
- **SEC-009** Minimização/LGPD: permissões `READ_MEDIA_IMAGES/VIDEO/VISUAL_USER_SELECTED` e `ACCESS_MEDIA_LOCATION` declaradas sem uso identificado (o código só solicita `manageExternalStorage`; 0 ocorrências de EXIF/GPS/MediaLocation em `lib/`); sem política de privacidade no repositório.

### 3.3 Experiência — 6/10

- **Bom:** design system documentado (`docs/stitch_folio_mobile_design_system/folio_design_system.md`), tokens em `core/theme/`, fluxos com "Desfazer" (`image_viewer_screen.dart:209-223`), skeleton/shimmer, aviso de que desinstalar apaga o Cofre.
- **UX-001** Acessibilidade fraca: 24 ocorrências de `Semantics`/`semanticLabel`/`tooltip` em 12 de 87 arquivos; tecla apagar do PIN sem rótulo (`vault_pin_screen.dart:258-261`); contraste/WCAG não medidos.
- **UX-002** Textos fixos em pt-BR, sem `flutter_localizations`/`intl` no `pubspec.yaml`.
- **UX-003** Orientação travada em retrato (`main.dart:18`) sem justificativa documentada.
- **UX-004** 355 usos de `Color(0x…)`/`Colors.*` em 49 arquivos contra 21 em `app_colors.dart`: tokens contornados (ex.: `folder_action_dialogs.dart:306`).
- **UX-005** Aviso de perda do Cofre ao desinstalar aparece só na criação do PIN (`vault_pin_screen.dart:174-182`); sem backup/exportação; diálogo de nome falha silenciosamente (SEC-007).
- **DX:** onboarding inexistente (README boilerplate, DOC-001), código legível e com comentários úteis em pt-BR.

### 3.4 Operações e Confiabilidade — 3/10

- **OPS-001** **Nenhum teste.** `test/` não existe; `git status` mostra `D test/favorites_repository_test.dart` e `D test/folders_controller_test.dart`; `build/unit_test_assets` indica que testes já rodaram. Cobertura: **não medida** (manifesto: [PULADO]). Operações destrutivas (mover/apagar/restaurar/cofre) sem rede de segurança.
- **OPS-002** Sem CI/CD: `.github/` contém apenas `modernize/java-upgrade` (hooks de ferramenta), nenhum workflow de build/teste/análise. Sem fastlane/codemagic.
- **OPS-003** Sem observabilidade: nenhum `debugPrint`/logger/crash reporting; 22 ocorrências de `catch (_)`/`ignore` em 12 arquivos engolem erros (ex.: `trash_repository_impl.dart:31,96,117,141`).
- **Resiliência (positivo):** `_move` valida tamanho (`trash_repository_impl.dart:103-120`), scanner ignora diretórios ilegíveis (`handleError`), cache de miniatura é tolerante a falha (`media_image.dart:88-93`).
- **Custos de cloud:** N/A (sem backend).
- **Branching:** apenas `master`; commits recentes sem convenção uniforme (`...`, `album`, `finalizacao` vs `feat(viewer): ...`).

### 3.5 Documentação e Governança — 3/10

- **DOC-001** `README.md` é o texto padrão do `flutter create`.
- **DOC-002** Sem ADR nem diagrama de arquitetura (existem guias de design/uso em `docs/*.md`, não lidos em profundidade).
- **DOC-003** Sem `CHANGELOG`, `LICENSE`, política de versionamento (`1.0.0+1`).
- **DOC-004** Licenças das dependências **não verificadas**: nem `pubspec.lock` nem `pub outdated` listam licenças; não foi executado scanner de licenças. Nenhuma licença foi afirmada.
- **Dependências (de `pub-outdated.json`):** entre as diretas, atualizáveis dentro das restrições atuais: `get_it` 8.3.0→9.3.0, `permission_handler` 12.0.3→13.0.2, `flutter_lints` 5.0.0→6.0.0, `image` 4.8.0→4.11.0. Com latest fora da restrição: `pro_image_editor` 12.0.0→14.32.0, `share_plus` 12.0.2→13.3.1, `video_player` 2.10.1→2.14.1, `flutter_svg` 2.3.0→2.5.1, `printing` 5.14.3→5.15.1, `pdf` 3.12.0→3.13.1, `cupertino_icons` 1.0.9→2.0.0. Nenhum pacote com `isDiscontinued` ou `isCurrentAffectedByAdvisory` verdadeiro. Não há política de atualização (sem Dependabot/Renovate).

### 3.6 Performance e Escalabilidade — 6/10

- **Bom:** miniaturas com buckets fixos (200/360/540/800) e invalidação por mtime+tamanho (`media_image.dart:17-23,35-50`); `stat` em lotes de 64; scanner como `Stream` com replay (`device_repository_impl.dart:58-83`); `GridView.builder`.
- **PERF-001** Cada abertura/refresh percorre todo o armazenamento (`device_scanner.dart:97-127`), com cache só em memória (`device_repository_impl.dart:16-20`): custo O(arquivos) proporcional ao tamanho da biblioteca; sem varredura incremental nem índice persistido (ver ARQ-005).
- Também: DEBT-006 (favoritos 3n I/O), DEBT-007 (cache sem limite/PNG), ARQ-003 (rebuild total na troca de tema).
- **Escala horizontal/CDN:** N/A (app local). A restrição é memória/I-O do dispositivo.

## 4. Pontuações e justificativas (rubrica de âncoras)

| Eixo | Nota | Faixa | Justificativa com evidência |
|------|------|-------|------------------------------|
| Fundamentos | 6 | 5–6 | 6 violações de camada citadas (ARQ-001), 27 chamadas `getIt` em 15 arquivos (ARQ-002), 5 arquivos >500 linhas (DEBT-001), 1 bug de lógica de migração (DEBT-003); estrutura por feature e DI centralizada seguram a nota. |
| Segurança | 4 | 3–4 | Cofre sem criptografia e PIN de 10⁴ combinações sem lockout (SEC-001/002), release com chave debug (SEC-003), permissão de acesso total (SEC-004); em contrapartida 0 segredos e 0 rede. |
| Experiência | 6 | 5–6 | 24 pontos de semântica em 12/87 arquivos, 0 l10n, tokens contornados 355×; design system e desfazer bem feitos. |
| Operações | 3 | 3–4 | 0 testes, 0 workflows de CI, 0 logging, 22 catches silenciosos; algumas defesas de I/O boas. |
| Documentação | 3 | 3–4 | README boilerplate, 0 ADR, 0 CHANGELOG, 0 LICENSE, licenças não verificadas; guias de design existem. |
| Performance | 6 | 5–6 | Cache de miniatura/lotes bons; varredura total, favoritos O(n), cache sem limite. |
| **Geral** | **4,7** | 3–4/5–6 | Média simples das 6 notas (28/6); sem arredondamento para cima porque Segurança e Operações são os eixos de maior risco para um app que move/apaga arquivos do usuário. |

## 5. Pontos fortes, atenções e críticos

### Pontos fortes (preservar)
| ID | Ponto | Evidência |
|----|-------|-----------|
| STR-001 | Organização feature-first e DI enxuta | `lib/features/*/{domain,data,presentation}`, `service_locator.dart` (36 linhas) |
| STR-002 | Privacidade por construção | Sem INTERNET no manifest principal; sem SDK de rede/analytics; 0 segredos |
| STR-003 | Movimentação segura na Lixeira | Conferência de tamanho antes de apagar origem; restauro com resolução de colisão (`trash_repository_impl.dart:103-133`) |
| STR-004 | Scan reativo com cache/replay | `device_repository_impl.dart:58-83` |
| STR-005 | Cache de miniaturas bem desenhado | Buckets, chave por mtime+size, falha não fatal (`media_image.dart`) |
| STR-006 | Disciplina de ciclo de vida | `FoldersController.dispose` dispõe os 9 notifiers; checagens `mounted` |
| STR-007 | Editor não destrutivo | "o original nunca é alterado" (`image_editor_screen.dart:30-31`) |
| STR-008 | Design system documentado | `docs/stitch_folio_mobile_design_system/folio_design_system.md`, `core/theme/` |

### Críticos
OPS-001, DEBT-002, SEC-001, SEC-003.

### Atenções (relevantes, não bloqueantes)
SEC-002, SEC-004, SEC-005, SEC-006, SEC-007, SEC-008, SEC-009, ARQ-001…006, DEBT-001, DEBT-003…009, OPS-002, OPS-003, UX-001…005, PERF-001, DOC-001…004.

## 6. Evolução desde a última análise

Não há análise anterior em `docs/` (nenhum dos 6 arquivos existia). Esta é a linha de base; não há IDs resolvidos, novos ou regressões a comparar.

## 7. Suposições e lacunas

- Suposição conservadora: o app pode ser distribuído (por isso SEC-003 é Crítica).
- Cobertura de teste, complexidade ciclomática, `flutter analyze` e grafo de dependências: **não medidos** (manifesto: apenas `pub outdated` rodou).
- Comportamentos que dependem de dispositivo (perda de favorito ao renomear, backup automático, aparência em recentes) estão marcados como "requer verificação".
- Evidências em `docs/_evidence/` contêm 3 execuções; foi usada a mais recente (`155409`).

## Apêndice — Índice de IDs

| ID | Título curto | Severidade/Prioridade | Detalhado em |
|----|--------------|-----------------------|--------------|
| SEC-001 | PIN fraco, hash simples, sem lockout | Crítica | ARCH §3.2; SECURITY |
| SEC-002 | Cofre sem criptografia / backup / biometria sem chave | Alta | ARCH §3.2; SECURITY |
| SEC-003 | Release assinado com chave debug | Crítica | ARCH §3.2; SECURITY |
| SEC-004 | MANAGE_EXTERNAL_STORAGE e Lixeira em storage compartilhado | Média | ARCH §3.2; SECURITY |
| SEC-005 | Miniaturas do Cofre em cache | Média | ARCH §3.2; SECURITY |
| SEC-006 | Sem FLAG_SECURE / re-bloqueio | Média | ARCH §3.2; SECURITY |
| SEC-007 | Validação de nome fraca e silenciosa | Baixa | ARCH §3.2; SECURITY |
| SEC-008 | Supply chain sem scanner de CVE | Média | ARCH §3.2; SECURITY |
| SEC-009 | Permissões sem uso / sem política de privacidade | Baixa | ARCH §3.2; SECURITY |
| ARQ-001 | Camadas violadas | Média | ARCH §3.1; DEBT |
| ARQ-002 | Service locator em UI | Média | ARCH §3.1; DEBT |
| ARQ-003 | Tema estático + rebuild forçado | Média | ARCH §3.1; DEBT |
| ARQ-004 | Caminhos hardcoded, Cofre acoplado à Lixeira | Baixa | ARCH §3.1; DEBT |
| ARQ-005 | Scanner por filesystem em vez de MediaStore | Alta | ARCH §3.1; DEBT |
| ARQ-006 | Sem sync com MediaStore fora do Cofre | Média | ARCH §3.1; DEBT |
| DEBT-001 | Telas gigantes | Média | ARCH §3.1; DEBT |
| DEBT-002 | Índice da Lixeira/Cofre frágil | Crítica | ARCH §3.1; DEBT |
| DEBT-003 | Migração legada do Cofre com bug | Média | ARCH §3.1; DEBT |
| DEBT-004 | moveImage sem verificação | Média | ARCH §3.1; DEBT |
| DEBT-005 | Dependências sem uso | Baixa | ARCH §3.1; DEBT |
| DEBT-006 | Favoritos O(n) e por caminho | Média | ARCH §3.1; DEBT |
| DEBT-007 | Cache de miniaturas sem limite | Média | ARCH §3.1; DEBT |
| DEBT-008 | Lixeira sem retenção | Média | ARCH §3.1; DEBT |
| DEBT-009 | Metadados de template / lints padrão | Baixa | ARCH §3.1; DEBT |
| OPS-001 | Zero testes | Crítica | ARCH §3.4; DEBT |
| OPS-002 | Sem CI/CD | Alta | ARCH §3.4; DEBT |
| OPS-003 | Sem observabilidade; catches silenciosos | Média | ARCH §3.4; DEBT |
| UX-001 | Acessibilidade fraca | Média | ARCH §3.3; DEBT |
| UX-002 | Sem l10n | Baixa | ARCH §3.3; DEBT |
| UX-003 | Retrato travado | Baixa | ARCH §3.3; DEBT |
| UX-004 | Tokens de cor contornados | Baixa | ARCH §3.3; DEBT |
| UX-005 | Aviso de perda do Cofre / falha silenciosa | Média | ARCH §3.3; DEBT |
| PERF-001 | Varredura completa a cada abertura | Média | ARCH §3.6; DEBT |
| DOC-001 | README boilerplate | Média | ARCH §3.5; DEBT |
| DOC-002 | Sem ADR/diagramas | Média | ARCH §3.5; DEBT |
| DOC-003 | Sem CHANGELOG/LICENSE/versionamento | Baixa | ARCH §3.5; DEBT |
| DOC-004 | Licenças não verificadas | Baixa | ARCH §3.5; SECURITY |
| STR-001…008 | Pontos fortes | n/a | ARCH §5 |
