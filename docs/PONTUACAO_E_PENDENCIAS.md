# Pontuação e pendências — Folio

Fonte: `ARCHITECTURAL_REVIEW.md`, `ACTION_PLAN.md` e `EXECUTIVE_SUMMARY.md` (análise de 2026-12-04). Atualizado depois da documentação e das correções de código (DEBT-002/003/004/005/009, SEC-001/003/005/006/007 e OPS-001).

## Nota geral: 6,0 de 10 (era 4,7)

A nota geral é a média simples das 6 notas abaixo.

> As notas que mudaram foram reestimadas por mim com a mesma régua da análise, com base no que foi alterado. O script de análise **não foi rodado de novo**, então isto é uma estimativa e não uma nova medição. Rodar o script outra vez dá a nota oficial.

| Parte | Nota | Por quê |
|---|---|---|
| Fundamentos (código) | **6/10** (igual) | Os bugs de integridade de dados (índice, migração, mover/copiar) foram corrigidos, mas o que puxava a nota para baixo segue igual: 6 violações de camada, 27 chamadas `getIt` nas telas e 5 arquivos com mais de 500 linhas. |
| Segurança | **6/10** (era 4) | PIN com hash lento e espera por tentativas, release assinado com keystore própria, `FLAG_SECURE` e re-bloqueio no Cofre, sem cache de miniaturas do Cofre e validação de nomes de arquivo. Seguem abertos: fotos do Cofre sem criptografia (SEC-002), permissão de acesso total (SEC-004) e permissões sem uso (SEC-009). |
| Experiência (UX) | **6/10** | Visual consistente, mas faltam acessibilidade e idiomas. |
| Operações | **5/10** (era 3) | 67 testes nas operações destrutivas, no PIN e na migração do Cofre. O workflow de CI existe, mas não rodou no GitHub. Continuam sem logs e com catches silenciosos. |
| Documentação | **7/10** (era 3) | README, CHANGELOG, CONTRIBUTING, arquitetura, 5 ADRs, licenças das dependências, rascunho da política de privacidade e comentários de API nas interfaces. Faltam LICENSE, o motivo real nos ADRs e política de atualização de dependências. |
| Performance | **6/10** | Há cache de miniaturas, mas a biblioteca é varrida inteira a cada abertura. |

## O que precisa ser feito

### 1. Agora (4 críticos)

| ID | Tarefa | Esforço |
|---|---|---|
| OPS-001 | ~~Criar testes das operações destrutivas~~ **Feito**: 67 testes (Lixeira, operações de arquivo, PIN, migração do Cofre, Favoritos, `FoldersController`) e cobertura gerada. O `widget_test.dart` deletado não foi restaurado (era o contador padrão, obsoleto). | G |
| DEBT-002 | ~~Proteger o índice da Lixeira/Cofre~~ **Feito**: escrita atômica, backup `.bak`, índice ruim guardado como `.corrupt`, órfãos reaparecem. 7 testes em `test/trash_repository_test.dart`. Falta conferir no aparelho. | M |
| SEC-001 | ~~Reforçar o PIN do Cofre~~ **Feito**: PBKDF2 (100 mil voltas), espera crescente persistente, migração do PIN antigo e PIN opcional de 4, 6 ou 8 dígitos (escolha na criação). Falta conferir a tela no aparelho. Os dados continuam sem criptografia (SEC-002). | M |
| SEC-003 | ~~Assinatura do release~~ **Feito**: keystore própria criada fora do projeto, `android/key.properties` liberado no git por decisão do titular (o `.jks` continua fora do projeto e ignorado), `FOLIO_REQUIRE_SIGNING=1` exige a chave e o APK release foi verificado com `apksigner` (CN=Folio). **Antes de publicar:** a senha atual é fraca; gere outra keystore com senha forte e faça backup. | P |

### 2. Até 4 semanas

| ID | Tarefa | Esforço |
|---|---|---|
| OPS-002 | CI com `flutter analyze`, `flutter test --coverage` e build release do APK: **workflow completo, ainda não executado no GitHub**. Sem os secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD` e `KEY_ALIAS` o APK sai assinado com a chave de debug (e o artefato avisa isso) | M |
| DEBT-003 | ~~Corrigir a migração legada do Cofre~~ **Feito** (move direto, sem passar pela galeria; campo morto `_files` removido) | P |
| DEBT-004 | ~~`moveImage`: conferir tamanho, limpar cópia parcial, tratar corrida~~ **Feito** (`copyImage` também) | P |
| SEC-005 | ~~Não cachear miniaturas do Cofre; purgar ao bloquear/excluir~~ **Feito** (`persist: false` no Cofre, `purgeThumbnails` ao bloquear, cache em memória limpo ao sair; 2 testes). Falta conferir no aparelho. | P |
| SEC-006 | ~~`FLAG_SECURE` no Cofre e re-bloqueio~~ **Feito** (canal nativo em `MainActivity.kt`; Cofre fecha após 10 s fora do app, `vaultRelockAfter`). Falta conferir no aparelho. | P |
| SEC-007 | ~~Validar nomes na camada de dados e mostrar erro no diálogo~~ **Feito** (`isValidFileName` em `image_file_operations.dart`: recusa vazio, `.`, `..`, `/`, `\`, NUL e mais de 255 bytes; `renameImage` lança `ArgumentError`; o diálogo mostra o erro no campo; também vale para renomear álbum; 2 testes) | P |
| SEC-008 | Dependabot (`.github/dependabot.yml`) e scanner de CVE OSV-Scanner (`.github/workflows/security.yml`, toda segunda e a cada mudança em `pubspec.lock`): **configurados, ainda não executados no GitHub**. Passa a feito depois da primeira execução | P |
| SEC-009 | 🟡 **Parcial.** Removidas `ACCESS_MEDIA_LOCATION` e `READ_MEDIA_VISUAL_USER_SELECTED` (nada no código as usa). Mantidas as demais por segurança até testar no aparelho. A política de privacidade segue como rascunho (falta o contato) | P |
| DEBT-005 | ~~Remover pacotes sem uso~~ **Feito**: `pro_image_editor`, `photo_manager_image_provider`, `cupertino_icons` e `image` (direto) saíram do `pubspec.yaml`; nenhum era importado. | P |
| DEBT-007 | 🟡 **Parcial.** Limite de 200 MB com evicção das miniaturas mais antigas ao abrir o app (`trimThumbnailCache`, 3 testes). A troca de PNG por JPEG/WebP **não foi feita**: o Flutter só codifica PNG sem o pacote `image` (removido em DEBT-005) | P |
| DEBT-009 | ~~`applicationId`, descrição e lints~~ **Feito**: `flutter_lints` 6.0.0 e lints extras (`unawaited_futures`, `prefer_final_locals`, `prefer_final_in_for_each`, `always_declare_return_types`, `avoid_print`, `cancel_subscriptions`); 9 avisos corrigidos. | P |
| UX-005 | Reforçar o aviso de perda do Cofre e o feedback de erro nos diálogos | P |
| DOC-001 | ~~Reescrever o README~~ **Feito** | P |
| DOC-003 | ~~CHANGELOG e convenção de commits~~ **Feitos.** Falta o **LICENSE**, que é decisão sua | P |
| DOC-004 | ~~Scanner de licenças~~ **Feito**: `docs/LICENCAS_DEPENDENCIAS.md` | P |

### 3. Em 1 a 3 meses

| ID | Tarefa | Esforço |
|---|---|---|
| SEC-002 | Criptografar arquivos e índice do Cofre com chave no Keystore (a correção mais completa de segurança) | G |
| SEC-004 | Reavaliar a permissão ampla e mover a Lixeira para armazenamento privado | M |
| ARQ-001 | Remover violações de camada | M |
| ARQ-002 | Injetar dependências por construtor em vez de `getIt` nas telas | M |
| ARQ-003 | Migrar o tema para `ThemeExtension`/`Theme.of` e remover o rebuild forçado (origem do bug do fundo claro) | M |
| ARQ-006 | Notificar o MediaStore em Lixeira/mover/renomear | M |
| DEBT-006 | Favoritos por id estável, sem `exists` em lote por toque | M |
| DEBT-008 | Política de retenção da Lixeira | M |
| OPS-003 | Logging estruturado e crash reporting (com consentimento) | M |
| UX-001 | Auditoria de acessibilidade | M |
| DOC-002 | ~~ADRs e diagrama de arquitetura~~ **Feito**: `docs/ARQUITETURA.md` e `docs/adr/` (5 ADRs) | M |

### 4. Longo prazo (3 a 12 meses)

| ID | Tarefa | Esforço |
|---|---|---|
| ARQ-005 | Leitura via MediaStore com índice persistido/incremental | G |
| PERF-001 | Eliminar a varredura completa a cada abertura | G |
| DEBT-001 | Quebrar telas grandes em widgets/controllers testáveis | G |
| ARQ-004 | Abstrair caminhos de armazenamento e desacoplar Cofre da Lixeira | P |
| UX-002 | Internacionalização | M |
| UX-003 | Suporte a landscape/tablet | P |
| UX-004 | Consolidar tokens de cor e eliminar cores literais | M |

## O essencial

Para uso pessoal, o que mais pesa é o **DEBT-002** (risco de perder o acesso às fotos), os **testes** e o **PIN**. Assinatura, política de privacidade e permissões só importam se for publicar na loja.

Esforço: P = pequeno, M = médio, G = grande.

## Documentação: o que foi feito

- [README.md](../README.md) reescrito: o que faz, requisitos, como rodar, atalhos `rps`, estrutura, permissões.
- [CHANGELOG.md](../CHANGELOG.md) criado, com a convenção de commits no README.
- [ARQUITETURA.md](ARQUITETURA.md) com camadas, features, onde cada dado fica e o fluxo de abertura.
- [ADRs](adr/README.md) 0001 a 0005: estrutura por feature e `get_it`, varredura por arquivos, Lixeira, Cofre e tema.
- [LICENCAS_DEPENDENCIAS.md](LICENCAS_DEPENDENCIAS.md): 118 pacotes, todos BSD-3, MIT ou Apache-2.0.
- [POLITICA_DE_PRIVACIDADE.md](POLITICA_DE_PRIVACIDADE.md): rascunho, falta o contato.
- [CONTRIBUTING.md](../CONTRIBUTING.md) e comentários `///` nas interfaces de `domain/`.
- `description` do `pubspec.yaml` corrigida.

## Documentação: o que falta

- **LICENSE:** decisão sua (o README diz que ainda não foi definida).
- **Política de privacidade:** preencher o contato e revisar antes de publicar.
- **Fonte Plus Jakarta Sans:** incluir o arquivo de licença (OFL) em `assets/fonts/`.
- **Política de atualização de dependências:** o Dependabot está configurado, mas só passa a valer depois que o repositório for enviado ao GitHub.
- Os ADRs foram escritos depois das decisões, a partir do código. Se você lembra do motivo original de alguma, vale corrigir o texto.
