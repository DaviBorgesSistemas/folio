# Plano de Ação — folio

| Campo | Valor |
|-------|-------|
| Projeto | folio |
| Data da análise | 2026-12-04 |
| Versão do documento | 1.0 |

Esforço e impacto são os definidos em `TECH_DEBT_REGISTER.md`/`ARCHITECTURAL_REVIEW.md` (não redefinidos aqui). Esforço: P/M/G. Responsável: Flutter (frontend/app), Android (nativo), DevOps, Segurança.

Legenda de status: ✅ feito · 🟡 parcial/em andamento · sem marca = pendente. Detalhes em `PONTUACAO_E_PENDENCIAS.md`.

## 1. Críticos — imediato (sprint atual)

| Tarefa | ID | Responsável | Esforço | Impacto | Eixo | Critério de aceite |
|--------|----|-------------|---------|---------|------|--------------------|
| ✅ **Feito** (67 testes passando; cobertura em `coverage/lcov.info`; migração do Cofre em `test/vault_migration_test.dart`; `widget_test.dart` não restaurado: era o contador padrão, obsoleto). Criar `test/` e cobrir `TrashRepositoryImpl`, `FavoritesRepositoryImpl`, `FoldersController`, migração do Cofre; restaurar os 2 testes deletados se ainda válidos | OPS-001 | Flutter | G | Alto | Operações | `flutter test` verde; relatório de cobertura gerado; ≥1 teste por operação destrutiva (mover, restaurar, apagar, bloquear) |
| ✅ **Feito** (escrita atômica, backup `.bak`, `.corrupt`, órfãos; 7 testes). Falta conferir no aparelho. Tornar índice da Lixeira/Cofre resiliente: escrita atômica (tmp + rename), não zerar em erro, reconstrução a partir dos arquivos | DEBT-002 | Flutter | M | Alto | Fundamentos | Teste com índice corrompido não perde itens; arquivos órfãos reaparecem na listagem |
| ✅ **Feito** (PBKDF2 100 mil voltas, espera persistente com backoff, PIN opcional de 4, 6 ou 8 dígitos). Falta conferir no aparelho. PIN: KDF lento, limite de tentativas com backoff, PIN maior opcional | SEC-001 | Segurança + Flutter | M | Alto | Segurança | 5 tentativas erradas disparam atraso persistente após reiniciar o app; hash não reproduzível com SHA-256 simples |
| ✅ **Feito** (keystore em `~/chaves/folio-release.jks`, `android/key.properties` liberado no git por decisão do titular, o `.jks` fica fora do projeto; release verificado com `apksigner`). Trocar por senha forte antes de publicar (`docs/ASSINATURA_RELEASE.md`). Assinatura release com keystore próprio fora do git | SEC-003 | DevOps/Android | P | Alto | Segurança | `build.gradle.kts` sem `debug` no `release`; `key.properties` no `.gitignore`; APK release verificado com `apksigner` |

## 2. Curto prazo (≤ 4 semanas)

| Tarefa | ID | Responsável | Esforço | Impacto | Eixo |
|--------|----|-------------|---------|---------|------|
| 🟡 **Workflow completo** (analyze, test --coverage e build release do APK em `.github/workflows/ci.yml`), mas **ainda não executado no GitHub**; para assinar no CI faltam os secrets. Pipeline CI: `flutter analyze`, `flutter test --coverage`, build release | OPS-002 | DevOps | M | Alto | Operações |
| ✅ **Feito.** Corrigir migração legada do Cofre (usar caminho efetivo restaurado; remover `_files`) | DEBT-003 | Flutter | P | Médio | Fundamentos |
| ✅ **Feito** (`copyImage` também). `moveImage`: conferir tamanho, limpar cópia parcial, tratar corrida | DEBT-004 | Flutter | P | Médio | Fundamentos |
| ✅ **Feito** (sem cache em disco no Cofre; miniaturas da galeria purgadas ao bloquear; cache em memória limpo ao sair). Falta conferir no aparelho. Não cachear miniaturas do Cofre; purgar ao bloquear/excluir | SEC-005 | Flutter | P | Médio | Segurança |
| ✅ **Feito** (`FLAG_SECURE` via canal nativo; Cofre fecha após 10 s fora do app). Falta conferir no aparelho. `FLAG_SECURE` no Cofre + re-bloqueio em `paused`/timeout | SEC-006 | Android + Flutter | P | Médio | Segurança |
| ✅ **Feito** (`isValidFileName` na camada de dados, erro no diálogo, 2 testes). Validar nomes na camada de dados e mostrar erro no diálogo | SEC-007 | Flutter | P | Baixo | Segurança |
| 🟡 **Workflows criados** (Dependabot em `.github/dependabot.yml`; scanner OSV em `.github/workflows/security.yml`, semanal e a cada mudança de dependência), **ainda não executados no GitHub**. Habilitar scanner de CVE e Dependabot/Renovate | SEC-008 | DevOps | P | Médio | Segurança |
| 🟡 **Parcial** (removidas `ACCESS_MEDIA_LOCATION` e `READ_MEDIA_VISUAL_USER_SELECTED`; falta o contato na política). Remover permissões sem uso; publicar política de privacidade | SEC-009 | Android/Produto | P | Baixo | Segurança |
| 🟡 **Parcial** (limite de 200 MB com evicção ao abrir o app; PNG→JPEG/WebP exigiria o pacote `image`). Limite/evicção do cache e trocar PNG por JPEG/WebP | DEBT-007 | Flutter | P | Médio | Performance |
| ✅ **Feito** (4 pacotes removidos; `image` segue só como transitivo do `pdf`). Remover `pro_image_editor`, `image`, `photo_manager_image_provider`, `cupertino_icons` (se confirmado) | DEBT-005 | Flutter | P | Baixo | Governança |
| ✅ **Feito** (`applicationId` e descrição já estavam; `flutter_lints` 6.0.0 e 6 lints extras). Definir `applicationId`, descrição e versão; ativar lints extras; atualizar `flutter_lints` | DEBT-009 | Flutter | P | Baixo | Fundamentos |
| Reforçar aviso de perda do Cofre e feedback de erro nos diálogos | UX-005 | Flutter | P | Médio | Experiência |
| ✅ **Feito.** Reescrever README (setup, arquitetura, comandos) | DOC-001 | Flutter | P | Médio | Documentação |
| 🟡 **Parcial** (CHANGELOG e convenção feitos; falta LICENSE, decisão do titular). Adicionar CHANGELOG, LICENSE (decisão do titular), convenção de commits | DOC-003 | Produto/Flutter | P | Baixo | Documentação |
| ✅ **Feito** (`docs/LICENCAS_DEPENDENCIAS.md`). Rodar scanner de licenças sobre `pubspec.lock` | DOC-004 | DevOps | P | Baixo | Documentação |

## 3. Médio prazo (1–3 meses)

| Tarefa | ID | Responsável | Esforço | Impacto | Eixo |
|--------|----|-------------|---------|---------|------|
| Criptografar arquivos e índice do Cofre com chave no Keystore; controlar backup | SEC-002 | Segurança + Android | G | Alto | Segurança |
| Reavaliar permissão ampla e mover Lixeira para armazenamento privado | SEC-004 | Android | M | Médio | Segurança |
| Remover violações de camada (mover `SortOption`, use cases para operações de arquivo) | ARQ-001 | Flutter | M | Médio | Fundamentos |
| Injetar dependências por construtor/provider em vez de `getIt` nas telas | ARQ-002 | Flutter | M | Médio | Fundamentos |
| Migrar tema para `ThemeExtension`/`Theme.of` e remover rebuild forçado | ARQ-003 | Flutter | M | Médio | Fundamentos |
| Notificar MediaStore em Lixeira/mover/renomear | ARQ-006 | Android + Flutter | M | Médio | Fundamentos |
| Favoritos por id estável, sem `exists` em lote por toque | DEBT-006 | Flutter | M | Médio | Performance |
| Política de retenção da Lixeira (ex.: purga automática configurável) | DEBT-008 | Flutter/Produto | M | Médio | Fundamentos |
| Logging estruturado e crash reporting (com consentimento) | OPS-003 | Flutter/DevOps | M | Médio | Operações |
| Auditoria e correção de acessibilidade (semântica, contraste, alvos) | UX-001 | Flutter/Design | M | Médio | Experiência |
| ✅ **Feito** (`docs/ARQUITETURA.md`, `docs/adr/`). ADRs e diagrama de arquitetura | DOC-002 | Flutter | M | Médio | Documentação |

## 4. Longo prazo (3–12 meses)

| Tarefa | ID | Responsável | Esforço | Impacto | Eixo |
|--------|----|-------------|---------|---------|------|
| ADR e implementação de leitura via MediaStore com índice persistido/incremental | ARQ-005 | Android + Flutter | G | Alto | Performance/Arquitetura |
| Eliminar varredura completa por abertura (depende de ARQ-005) | PERF-001 | Flutter | G | Médio | Performance |
| Quebrar telas grandes em widgets/controllers testáveis | DEBT-001 | Flutter | G | Médio | Fundamentos |
| Abstrair caminhos de armazenamento e desacoplar Cofre da Lixeira | ARQ-004 | Flutter | P | Baixo | Fundamentos |
| Internacionalização (`flutter_localizations`/ARB) | UX-002 | Flutter | M | Médio | Experiência |
| Avaliar suporte a landscape/tablet | UX-003 | Flutter/Design | P | Baixo | Experiência |
| Consolidar tokens de cor e eliminar cores literais | UX-004 | Flutter/Design | M | Baixo | Experiência |
