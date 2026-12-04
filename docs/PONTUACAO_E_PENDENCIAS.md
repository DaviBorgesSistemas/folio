# Pontuação e pendências — Folio

Fonte: `ARCHITECTURAL_REVIEW.md`, `ACTION_PLAN.md` e `EXECUTIVE_SUMMARY.md` (análise de 2026-12-04). Atualizado depois da documentação e das correções de código (DEBT-002/003/004/005/006/007/008/009, SEC-001/003/005/006/007/009, ARQ-006, OPS-001/003, UX-001/005; veja o registro completo em `TECH_DEBT_REGISTER.md`).

## Nota geral: 6,5 de 10 (era 4,7)

A nota geral é a média simples das 6 notas abaixo.

> As notas que mudaram foram reestimadas por mim com a mesma régua da análise, com base no que foi alterado. O script de análise **não foi rodado de novo**, então isto é uma estimativa e não uma nova medição. Rodar o script outra vez dá a nota oficial.

| Parte | Nota | Por quê |
|---|---|---|
| Fundamentos (código) | **6/10** (igual) | Integridade de dados corrigida e `domain`/`data`/`shared` não importam mais `presentation`. Seguem as telas importando `data` direto, 27 chamadas `getIt` nas telas e 5 arquivos com mais de 500 linhas. |
| Segurança | **6/10** (era 4) | PIN com hash lento e espera por tentativas, release assinado com keystore própria, `FLAG_SECURE` e re-bloqueio no Cofre, sem cache de miniaturas do Cofre, nomes de arquivo validados e permissões `READ_MEDIA_*` removidas. Seguem abertos: fotos do Cofre sem criptografia (SEC-002) e permissão de acesso total aos arquivos (SEC-004). |
| Experiência (UX) | **7/10** (era 6) | Visual consistente, feedback de erro em todas as operações de arquivo, aviso de perda do Cofre e acessibilidade testada (rótulos, alvos de 48 dp, contraste 4,5:1). Faltam idiomas, o TalkBack no aparelho e retrato/landscape. |
| Operações | **7/10** (era 3) | 80 testes (unitários, de acessibilidade e 6 de integração no aparelho), log local de erros exportável, CI verde no GitHub (analyze, testes, build release) e Dependabot e scanner de CVE ativos. Falta assinar o APK no CI (secrets) e crash reporting externo (descartado por ora). |
| Documentação | **7/10** (era 3) | README, CHANGELOG, CONTRIBUTING, arquitetura, 5 ADRs, licenças das dependências, rascunho da política de privacidade e comentários de API nas interfaces. Faltam LICENSE, o motivo real nos ADRs e política de atualização de dependências. |
| Performance | **6/10** | Cache de miniaturas em JPEG com limite de 200 MB e favoritos sem `exists` por toque. A biblioteca ainda é varrida inteira a cada abertura (ARQ-005/PERF-001). |

## O que precisa ser feito

**22 de 37 débitos feitos, 5 parciais, 10 pendentes.** Os 4 críticos (OPS-001, DEBT-002, SEC-001, SEC-003) estão feitos. Itens concluídos saem desta lista; o detalhe de cada um está em `TECH_DEBT_REGISTER.md` e `ACTION_PLAN.md`.

### 1. Falta só você

| ID | Tarefa | O que falta | Esforço |
|---|---|---|---|
| DOC-003 | LICENSE | Escolher a licença (MIT, Apache-2.0 ou proprietária) | P |
| SEC-009 | Política de privacidade | Preencher o contato e revisar (permissões já removidas) | P |
| OPS-002 | Assinar o APK no CI | O CI já roda no GitHub e passa. Criar os secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` | P |

### 2. Falta conferir no aparelho

DEBT-002, SEC-001, SEC-005, SEC-006, ARQ-006 e UX-001 (TalkBack). Antes de publicar, gerar keystore com senha forte (SEC-003). O teste de integração desinstala o app e apaga o Cofre: use emulador ou aparelho de teste.

### 3. Falta eu fazer (parciais)

| ID | Tarefa | O que falta | Esforço |
|---|---|---|---|
| ARQ-002 | Injeção de dependências | Vault, PIN e Lixeira já aceitam injeção (5 testes de widget); falta o resto das telas | M |
| ARQ-001 | Camadas | `domain`/`data`/`shared` já estão limpos; falta as telas usarem use cases em vez de `data` direto (junto com o ARQ-002) | M |
| DEBT-006 | Favoritos | Sem `exists` por toque já feito; falta o id estável (exige MediaStore nativo e aparelho) | M |

### 4. Médio prazo (1 a 3 meses), pendentes

| ID | Tarefa | Esforço |
|---|---|---|
| SEC-002 | Criptografar arquivos e índice do Cofre com chave no Keystore (a correção mais completa de segurança) | G |
| SEC-004 | Reavaliar a permissão ampla e mover a Lixeira para armazenamento privado | M |
| ARQ-003 | Migrar o tema para `ThemeExtension`/`Theme.of` e remover o rebuild forçado (origem do bug do fundo claro) | M |

### 5. Longo prazo (3 a 12 meses), pendentes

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
