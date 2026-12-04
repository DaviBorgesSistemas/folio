# Registro de Débito Técnico — folio

| Campo | Valor |
|-------|-------|
| Projeto | folio |
| Data da análise | 2026-12-04 |
| Versão do documento | 1.1 (status atualizado) |

Esforço: P (≤2 dias), M (≤2 semanas), G (>2 semanas). Detalhes e evidências de cada ID estão em `ARCHITECTURAL_REVIEW.md` (ARQ/DEBT/OPS/UX/PERF/DOC) e `SECURITY_REPORT.md` (SEC).

> A descrição, a severidade e o impacto de cada linha são do diagnóstico de 2026-12-04 e **não foram reescritos**; só a coluna **Status** reflete o estado atual. Os outros relatórios (`ARCHITECTURAL_REVIEW`, `SECURITY_REPORT`, `IMPROVEMENT_ROADMAP`, `EXECUTIVE_SUMMARY`) também são o instantâneo original. O estado vivo está aqui, em `ACTION_PLAN.md` e em `PONTUACAO_E_PENDENCIAS.md`.

## 1. Catálogo

| ID | Descrição | Categoria | Severidade | Esforço | Impacto se não resolvido | Status |
|----|-----------|-----------|-----------|---------|--------------------------|--------|
| OPS-001 | Zero testes; `test/` inexistente, 2 arquivos deletados no working tree | testes | Crítica | G | Regressão silenciosa em operações destrutivas (mover/apagar/restaurar/cofre) | ✅ Feito |
| DEBT-002 | Índice JSON da Lixeira/Cofre zerado em erro de leitura, sem escrita atômica | código | Crítica | M | Arquivos do Cofre/Lixeira órfãos (perda de acesso) | ✅ Feito (conferir no aparelho) |
| SEC-001 | PIN 4 dígitos, SHA-256 1 iteração, sem lockout | código/segurança | Crítica | M | Cofre contornável | ✅ Feito (conferir no aparelho) |
| SEC-003 | Release assinado com chave debug | infra | Crítica | P | Impossível publicar/atualizar com segurança | ✅ Feito (trocar a senha da keystore antes de publicar) |
| SEC-002 | Cofre sem criptografia, backup não controlado | arquitetura/segurança | Alta | G | Promessa de privacidade não cumprida | ⬜ Pendente |
| ARQ-005 | Scanner por filesystem em vez de MediaStore | arquitetura | Alta | G | Dependência de MANAGE_EXTERNAL_STORAGE, risco de política e performance | ⬜ Pendente |
| OPS-002 | Sem CI/CD | infra | Alta | M | Builds/análises não reprodutíveis, sem gate de qualidade | ✅ Feito (CI verde no GitHub; falta criar os secrets para assinar o APK) |
| SEC-004 | MANAGE_EXTERNAL_STORAGE + Lixeira compartilhada | arquitetura/segurança | Média | M | Exposição de fotos "excluídas"; rejeição na loja | ⬜ Pendente |
| SEC-005 | Miniaturas do Cofre em cache em claro | código/segurança | Média | P | Vazamento de conteúdo protegido | ✅ Feito (conferir no aparelho) |
| SEC-006 | Sem FLAG_SECURE / re-bloqueio | código/segurança | Média | P | Exposição em recentes/sessão aberta | ✅ Feito (conferir no aparelho) |
| SEC-008 | Sem scanner de CVE/política de atualização | infra | Média | P | Vulnerabilidades de dependência não detectadas | ✅ Feito (scanner e Dependabot rodando no GitHub) |
| ARQ-001 | Camadas violadas (UI→data, controller→widget, shared→feature) | arquitetura | Média | M | Acoplamento, mudanças caras | 🟡 Parcial (camadas inferiores limpas; telas ainda importam `data`) |
| ARQ-002 | Service locator em 15 arquivos de UI | arquitetura | Média | M | Testes de widget inviáveis | 🟡 Parcial (PIN, Cofre e Lixeira injetáveis, com testes de widget; falta o resto das telas) |
| ARQ-003 | Tema estático global + rebuild forçado | arquitetura | Média | M | Bugs de tema, custo de rebuild | ⬜ Pendente |
| ARQ-006 | Sem sync com MediaStore fora do Cofre | arquitetura | Média | M | Outras galerias listam itens inexistentes | ✅ Feito (conferir no aparelho) |
| DEBT-001 | 5 arquivos >500 linhas (máx. 834) | código | Média | G | Manutenção/risco de regressão | ⬜ Pendente |
| DEBT-003 | Migração legada do Cofre pode mover arquivo errado; campo morto | código | Média | P | Perda/exposição de arquivos na migração | ✅ Feito |
| DEBT-004 | `moveImage` sem verificação de cópia; `_freePath` com corrida | código | Média | P | Cópia truncada seguida de exclusão da origem | ✅ Feito |
| DEBT-006 | Favoritos: 3n `exists` por toque; por caminho | código | Média | M | Lentidão e perda de favoritos ao renomear/mover (*verificar*) | 🟡 Parcial (sem `exists` por toque; falta id estável) |
| DEBT-007 | Cache de miniaturas sem limite, em PNG | código/infra | Média | P | Crescimento de armazenamento | ✅ Feito (limite de 200 MB e JPEG nas fotos) |
| DEBT-008 | Lixeira sem retenção | arquitetura | Média | M | Espaço consumido indefinidamente | ✅ Feito |
| OPS-003 | Sem logging/crash reporting; 22 catches silenciosos | infra | Média | M | Falhas invisíveis em campo | ✅ Feito (log local exportável nas Definições; sem crash reporting externo, por privacidade) |
| UX-001 | Acessibilidade fraca | código | Média | M | Exclusão de usuários, não conformidade WCAG | ✅ Feito (rótulos, alvos de 48 dp e contraste 4,5:1 testados; conferir TalkBack no aparelho) |
| UX-005 | Aviso de perda do Cofre só na criação; falha silenciosa do diálogo de nome | código | Média | P | Perda de dados percebida | ✅ Feito |
| PERF-001 | Varredura completa a cada abertura | arquitetura | Média | G | Lentidão em bibliotecas grandes | ⬜ Pendente |
| DOC-001 | README é boilerplate | docs | Média | P | Onboarding lento | ✅ Feito |
| DOC-002 | Sem ADR/diagramas | docs | Média | M | Decisões perdidas | ✅ Feito |
| SEC-007 | Validação de nome fraca/silenciosa | código | Baixa | P | Comportamento confuso | ✅ Feito |
| SEC-009 | Permissões sem uso; sem política de privacidade | infra | Baixa | P | Fricção em loja/LGPD | 🟡 Parcial (permissões removidas; falta o contato na política) |
| ARQ-004 | `/storage/emulated/0` hardcoded; Cofre acoplado à Lixeira | arquitetura | Baixa | P | Quebra em multiusuário/volumes; portabilidade | ⬜ Pendente |
| DEBT-005 | 4 dependências sem uso | código | Baixa | P | Tamanho do app, superfície de supply chain | ✅ Feito |
| DEBT-009 | Metadados de template, lints padrão, `flutter_lints` desatualizado | infra | Baixa | P | Qualidade/identidade do produto | ✅ Feito |
| UX-002 | Sem l10n | código | Baixa | M | Bloqueia outros idiomas | ⬜ Pendente |
| UX-003 | Retrato travado | código | Baixa | P | Uso ruim em tablets/landscape | ⬜ Pendente |
| UX-004 | Tokens de cor contornados (355 usos) | código | Baixa | M | Inconsistência visual | ⬜ Pendente |
| DOC-003 | Sem CHANGELOG/LICENSE/versionamento | docs | Baixa | P | Governança fraca | 🟡 Parcial (CHANGELOG feito; falta LICENSE) |
| DOC-004 | Licenças não verificadas | docs | Baixa | P | Risco de conformidade desconhecido | ✅ Feito |

## 1.1 Débitos em aberto

**Pendentes (10):**

| ID | Débito | Severidade | Esforço | Por que ainda não |
|----|--------|-----------|---------|-------------------|
| SEC-002 | Cofre sem criptografia | Alta | G | Muda o formato dos arquivos; só com aparelho e backup |
| ARQ-005 | Leitura via MediaStore persistida | Alta | G | Decisão arquitetural (ADR) antes |
| SEC-004 | Permissão ampla e Lixeira pública | Média | M | Decisão de produto (loja) |
| ARQ-003 | Tema estático e rebuild forçado | Média | M | Idem |
| DEBT-001 | 5 arquivos com mais de 500 linhas | Média | G | Depende de testes de widget |
| PERF-001 | Varredura completa a cada abertura | Média | G | Depende do ARQ-005 |
| ARQ-004 | Caminhos hardcoded | Baixa | P | Aceitável (só Android) |
| UX-002 | Sem l10n | Baixa | M | Público único pt-BR |
| UX-003 | Retrato travado | Baixa | P | Decisão de produto |
| UX-004 | Tokens de cor contornados | Baixa | M | Junto com o ARQ-003 |

**Parciais (5):** SEC-009, ARQ-001, ARQ-002, DEBT-006 e DOC-003, com o que falta na coluna Status acima.

**Feitos (22):** OPS-001, OPS-002, SEC-008, DEBT-007, OPS-003, UX-001, DEBT-002, SEC-001, SEC-003, SEC-005, SEC-006, SEC-007, ARQ-006, DEBT-003, DEBT-004, DEBT-005, DEBT-008, DEBT-009, UX-005, DOC-001, DOC-002, DOC-004 (SEC-003 com a ressalva da senha da keystore).

## 2. Críticos vs. aceitáveis

**Críticos (todos feitos; falta conferir DEBT-002 e SEC-001 no aparelho):** OPS-001, DEBT-002, SEC-001, SEC-003 — afetam integridade dos dados do usuário, a promessa de privacidade e a capacidade de entregar o app.

**Aceitáveis por ora (com justificativa):**
- **ARQ-004 (caminhos hardcoded):** o produto é declaradamente Android e o volume primário cobre o caso comum; só vira problema com iOS/multiusuário.
- **UX-003 (retrato travado):** decisão de produto plausível para uma galeria mobile; revisar só se houver demanda por tablet.
- **UX-002 (sem l10n):** público único pt-BR no momento; custo cresce com o código, então migrar antes de adicionar idiomas.
- **UX-004 (tokens contornados):** cosmético; resolver junto com ARQ-003.
- **DEBT-001 (telas grandes):** funcional hoje; refatorar de forma incremental, protegida por testes (depende de OPS-001).
- **DOC-003 (CHANGELOG/LICENSE):** relevante só ao distribuir; LICENSE deve ser decidida pelo titular.

## 3. Priorização recomendada
1. **Rede de segurança primeiro:** OPS-001 (testes de `TrashRepositoryImpl`, `FavoritesRepositoryImpl`, `FoldersController`, migração do Cofre) e OPS-002 (CI com `flutter analyze` + `flutter test`).
2. **Integridade de dados:** DEBT-002 → DEBT-003 → DEBT-004 (todas pequenas/médias, com testes).
3. **Segurança do Cofre:** SEC-001 e SEC-003 imediatos; SEC-005/006 rápidos; SEC-002 como projeto próprio.
4. **Higiene barata:** DEBT-005, DEBT-009, DOC-001, SEC-008, SEC-009.
5. **Estrutural:** ARQ-001/002/003 antes de DEBT-001; ARQ-005 como decisão arquitetural (ADR) antes de implementar.
