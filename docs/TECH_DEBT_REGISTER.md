# Registro de Débito Técnico — folio

| Campo | Valor |
|-------|-------|
| Projeto | folio |
| Data da análise | 2026-12-04 |
| Versão do documento | 1.0 |

Esforço: P (≤2 dias), M (≤2 semanas), G (>2 semanas). Detalhes e evidências de cada ID estão em `ARCHITECTURAL_REVIEW.md` (ARQ/DEBT/OPS/UX/PERF/DOC) e `SECURITY_REPORT.md` (SEC).

## 1. Catálogo

| ID | Descrição | Categoria | Severidade | Esforço | Impacto se não resolvido |
|----|-----------|-----------|-----------|---------|--------------------------|
| OPS-001 | Zero testes; `test/` inexistente, 2 arquivos deletados no working tree | testes | Crítica | G | Regressão silenciosa em operações destrutivas (mover/apagar/restaurar/cofre) |
| DEBT-002 | Índice JSON da Lixeira/Cofre zerado em erro de leitura, sem escrita atômica | código | Crítica | M | Arquivos do Cofre/Lixeira órfãos (perda de acesso) |
| SEC-001 | PIN 4 dígitos, SHA-256 1 iteração, sem lockout | código/segurança | Crítica | M | Cofre contornável |
| SEC-003 | Release assinado com chave debug | infra | Crítica | P | Impossível publicar/atualizar com segurança |
| SEC-002 | Cofre sem criptografia, backup não controlado | arquitetura/segurança | Alta | G | Promessa de privacidade não cumprida |
| ARQ-005 | Scanner por filesystem em vez de MediaStore | arquitetura | Alta | G | Dependência de MANAGE_EXTERNAL_STORAGE, risco de política e performance |
| OPS-002 | Sem CI/CD | infra | Alta | M | Builds/análises não reprodutíveis, sem gate de qualidade |
| SEC-004 | MANAGE_EXTERNAL_STORAGE + Lixeira compartilhada | arquitetura/segurança | Média | M | Exposição de fotos "excluídas"; rejeição na loja |
| SEC-005 | Miniaturas do Cofre em cache em claro | código/segurança | Média | P | Vazamento de conteúdo protegido |
| SEC-006 | Sem FLAG_SECURE / re-bloqueio | código/segurança | Média | P | Exposição em recentes/sessão aberta |
| SEC-008 | Sem scanner de CVE/política de atualização | infra | Média | P | Vulnerabilidades de dependência não detectadas |
| ARQ-001 | Camadas violadas (UI→data, controller→widget, shared→feature) | arquitetura | Média | M | Acoplamento, mudanças caras |
| ARQ-002 | Service locator em 15 arquivos de UI | arquitetura | Média | M | Testes de widget inviáveis |
| ARQ-003 | Tema estático global + rebuild forçado | arquitetura | Média | M | Bugs de tema, custo de rebuild |
| ARQ-006 | Sem sync com MediaStore fora do Cofre | arquitetura | Média | M | Outras galerias listam itens inexistentes |
| DEBT-001 | 5 arquivos >500 linhas (máx. 834) | código | Média | G | Manutenção/risco de regressão |
| DEBT-003 | Migração legada do Cofre pode mover arquivo errado; campo morto | código | Média | P | Perda/exposição de arquivos na migração |
| DEBT-004 | `moveImage` sem verificação de cópia; `_freePath` com corrida | código | Média | P | Cópia truncada seguida de exclusão da origem |
| DEBT-006 | Favoritos: 3n `exists` por toque; por caminho | código | Média | M | Lentidão e perda de favoritos ao renomear/mover (*verificar*) |
| DEBT-007 | Cache de miniaturas sem limite, em PNG | código/infra | Média | P | Crescimento de armazenamento |
| DEBT-008 | Lixeira sem retenção | arquitetura | Média | M | Espaço consumido indefinidamente |
| OPS-003 | Sem logging/crash reporting; 22 catches silenciosos | infra | Média | M | Falhas invisíveis em campo |
| UX-001 | Acessibilidade fraca | código | Média | M | Exclusão de usuários, não conformidade WCAG |
| UX-005 | Aviso de perda do Cofre só na criação; falha silenciosa do diálogo de nome | código | Média | P | Perda de dados percebida |
| PERF-001 | Varredura completa a cada abertura | arquitetura | Média | G | Lentidão em bibliotecas grandes |
| DOC-001 | README é boilerplate | docs | Média | P | Onboarding lento |
| DOC-002 | Sem ADR/diagramas | docs | Média | M | Decisões perdidas |
| SEC-007 | Validação de nome fraca/silenciosa | código | Baixa | P | Comportamento confuso |
| SEC-009 | Permissões sem uso; sem política de privacidade | infra | Baixa | P | Fricção em loja/LGPD |
| ARQ-004 | `/storage/emulated/0` hardcoded; Cofre acoplado à Lixeira | arquitetura | Baixa | P | Quebra em multiusuário/volumes; portabilidade |
| DEBT-005 | 4 dependências sem uso | código | Baixa | P | Tamanho do app, superfície de supply chain |
| DEBT-009 | Metadados de template, lints padrão, `flutter_lints` desatualizado | infra | Baixa | P | Qualidade/identidade do produto |
| UX-002 | Sem l10n | código | Baixa | M | Bloqueia outros idiomas |
| UX-003 | Retrato travado | código | Baixa | P | Uso ruim em tablets/landscape |
| UX-004 | Tokens de cor contornados (355 usos) | código | Baixa | M | Inconsistência visual |
| DOC-003 | Sem CHANGELOG/LICENSE/versionamento | docs | Baixa | P | Governança fraca |
| DOC-004 | Licenças não verificadas | docs | Baixa | P | Risco de conformidade desconhecido |

## 2. Críticos vs. aceitáveis

**Críticos (resolver já):** OPS-001, DEBT-002, SEC-001, SEC-003 — afetam integridade dos dados do usuário, a promessa de privacidade e a capacidade de entregar o app.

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
