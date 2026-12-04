# Registro de Débito Técnico — folio

| Campo | Valor |
|-------|-------|
| Projeto | folio |
| Data da análise | 2026-12-04 |
| Versão do documento | 1.1 (status atualizado) |

Esforço: P (≤2 dias), M (≤2 semanas), G (>2 semanas). Detalhes e evidências de cada ID estão em `ARCHITECTURAL_REVIEW.md` (ARQ/DEBT/OPS/UX/PERF/DOC) e `SECURITY_REPORT.md` (SEC).

> Itens já concluídos (22 de 37) foram retirados desta lista; o histórico está em `CHANGELOG.md`. Restam **5 parciais e 10 pendentes**. A descrição, a severidade e o impacto de cada linha são do diagnóstico de 2026-12-04 e **não foram reescritos**; só a coluna **Status** reflete o estado atual. Os outros relatórios (`ARCHITECTURAL_REVIEW`, `SECURITY_REPORT`, `IMPROVEMENT_ROADMAP`, `EXECUTIVE_SUMMARY`) também são o instantâneo original. O estado vivo está aqui, em `ACTION_PLAN.md` e em `PONTUACAO_E_PENDENCIAS.md`.

## 1. Catálogo

| ID | Descrição | Categoria | Severidade | Esforço | Impacto se não resolvido | Status |
|----|-----------|-----------|-----------|---------|--------------------------|--------|
| SEC-002 | Cofre sem criptografia, backup não controlado | arquitetura/segurança | Alta | G | Promessa de privacidade não cumprida | ⬜ Pendente |
| ARQ-005 | Scanner por filesystem em vez de MediaStore | arquitetura | Alta | G | Dependência de MANAGE_EXTERNAL_STORAGE, risco de política e performance | ⬜ Pendente |
| SEC-004 | MANAGE_EXTERNAL_STORAGE + Lixeira compartilhada | arquitetura/segurança | Média | M | Exposição de fotos "excluídas"; rejeição na loja | ⬜ Pendente |
| ARQ-001 | Camadas violadas (UI→data, controller→widget, shared→feature) | arquitetura | Média | M | Acoplamento, mudanças caras | 🟡 Parcial (camadas inferiores limpas; telas ainda importam `data`) |
| ARQ-002 | Service locator em 15 arquivos de UI | arquitetura | Média | M | Testes de widget inviáveis | 🟡 Parcial (PIN, Cofre e Lixeira injetáveis, com testes de widget; falta o resto das telas) |
| ARQ-003 | Tema estático global + rebuild forçado | arquitetura | Média | M | Bugs de tema, custo de rebuild | ⬜ Pendente |
| DEBT-001 | 5 arquivos >500 linhas (máx. 834) | código | Média | G | Manutenção/risco de regressão | ⬜ Pendente |
| DEBT-006 | Favoritos: 3n `exists` por toque; por caminho | código | Média | M | Lentidão e perda de favoritos ao renomear/mover (*verificar*) | 🟡 Parcial (sem `exists` por toque; falta id estável) |
| PERF-001 | Varredura completa a cada abertura | arquitetura | Média | G | Lentidão em bibliotecas grandes | ⬜ Pendente |
| SEC-009 | Permissões sem uso; sem política de privacidade | infra | Baixa | P | Fricção em loja/LGPD | 🟡 Parcial (permissões removidas; falta o contato na política) |
| ARQ-004 | `/storage/emulated/0` hardcoded; Cofre acoplado à Lixeira | arquitetura | Baixa | P | Quebra em multiusuário/volumes; portabilidade | ⬜ Pendente |
| UX-002 | Sem l10n | código | Baixa | M | Bloqueia outros idiomas | ⬜ Pendente |
| UX-003 | Retrato travado | código | Baixa | P | Uso ruim em tablets/landscape | ⬜ Pendente |
| UX-004 | Tokens de cor contornados (355 usos) | código | Baixa | M | Inconsistência visual | ⬜ Pendente |
| DOC-003 | Sem CHANGELOG/LICENSE/versionamento | docs | Baixa | P | Governança fraca | 🟡 Parcial (CHANGELOG feito; falta LICENSE) |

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


## 2. Críticos vs. aceitáveis

**Críticos:** os 4 (OPS-001, DEBT-002, SEC-001, SEC-003) estão feitos; falta conferir DEBT-002 e SEC-001 no aparelho.

**Aceitáveis por ora (com justificativa):**
- **ARQ-004 (caminhos hardcoded):** o produto é declaradamente Android e o volume primário cobre o caso comum; só vira problema com iOS/multiusuário.
- **UX-003 (retrato travado):** decisão de produto plausível para uma galeria mobile; revisar só se houver demanda por tablet.
- **UX-002 (sem l10n):** público único pt-BR no momento; custo cresce com o código, então migrar antes de adicionar idiomas.
- **UX-004 (tokens contornados):** cosmético; resolver junto com ARQ-003.
- **DEBT-001 (telas grandes):** funcional hoje; refatorar de forma incremental, protegida por testes (depende de OPS-001).
- **DOC-003 (CHANGELOG/LICENSE):** relevante só ao distribuir; LICENSE deve ser decidida pelo titular.

## 3. Priorização do que resta
1. **Você:** LICENSE (DOC-003), contato da política (SEC-009), secrets do CI para assinar o APK e conferir no aparelho o que foi feito (veja `PROXIMOS_PASSOS.md`).
2. **Estrutural pequeno:** ARQ-002 e ARQ-001 nas telas restantes (mesmo padrão já usado no Cofre e na Lixeira).
3. **Segurança:** SEC-002 (criptografar o Cofre) como projeto próprio, com aparelho e backup.
4. **Estrutural grande:** ARQ-003 (tema) e DEBT-001 (telas grandes), protegidos por testes de widget.
5. **Arquitetura de longo prazo:** ARQ-005 (ADR antes), depois PERF-001.
