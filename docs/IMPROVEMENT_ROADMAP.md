# Roadmap de Melhorias — folio

> **Instantâneo de 2026-12-04.** Este relatório descreve o projeto na data da análise e não é atualizado. O status atual de cada item está em [TECH_DEBT_REGISTER.md](TECH_DEBT_REGISTER.md).

| Campo | Valor |
|-------|-------|
| Projeto | folio |
| Data da análise | 2026-12-04 |
| Versão do documento | 1.0 |

Todas as iniciativas agrupam IDs já definidos em `ACTION_PLAN.md`. Q1 = próximos 3 meses a partir de 2026-12-04 (inclui itens "imediato", "curto" e "médio prazo" do plano), Q2–Q4 = demais trimestres. Como o Q1 é denso, a sequência sugerida dentro dele é: mês 1 = críticos e curto prazo; meses 2–3 = médio prazo.

## Quick wins (melhor relação impacto/esforço)

| ID | Ação | Esforço | Impacto |
|----|------|---------|---------|
| SEC-003 | Assinatura de release com keystore próprio | P | Alto |
| DEBT-004 | Verificação de cópia em `moveImage` | P | Médio |
| DEBT-003 | Corrigir migração legada do Cofre | P | Médio |
| SEC-005 | Não cachear miniaturas do Cofre | P | Médio |
| SEC-006 | FLAG_SECURE + re-bloqueio | P | Médio |
| DEBT-007 | Limite do cache de miniaturas | P | Médio |
| DOC-001 | README real | P | Médio |
| UX-005 | Aviso de perda do Cofre e feedback de erro | P | Médio |
| DEBT-005 / DEBT-009 / SEC-009 | Higiene de dependências, metadados, permissões | P | Baixo |

Apenas SEC-003 é "alto impacto + baixo esforço" estrito; os demais são os de menor custo entre os de impacto Médio.

## Q1 — Fundações de confiabilidade e segurança

| Iniciativa | IDs | Objetivo | Eixo | Dependências | Métrica de sucesso |
|-----------|-----|----------|------|--------------|--------------------|
| I1. Rede de segurança (testes + CI) | OPS-001, OPS-002, DEBT-009 | Tornar mudanças verificáveis | Operações | — | Cobertura medida e publicada; CI bloqueia merge com falha; 0 avisos do `flutter analyze` |
| I2. Integridade de dados Lixeira/Cofre | DEBT-002, DEBT-003, DEBT-004, DEBT-008, ARQ-006, SEC-007 | Nunca perder/orfanar arquivos | Fundamentos | I1 (testes) | 0 itens órfãos em teste de corrupção; retenção configurável; validação de nomes testada |
| I3. Endurecimento do Cofre | SEC-001, SEC-005, SEC-006, UX-005 | Cofre resistente a força bruta, vazamento de cache e captura de tela | Segurança | I2 (índice estável) | Lockout comprovado por teste; nenhuma miniatura do Cofre no cache; `FLAG_SECURE` ativo |
| I4. Prontidão de release e supply chain | SEC-003, SEC-008, SEC-009, DEBT-005, DOC-003, DOC-004 | Poder publicar com identidade e conformidade | Segurança/Governança | I1 (CI para assinar) | APK release assinado com keystore próprio; scanner de CVE/licença rodando; permissões mínimas |
| I5. Documentação base | DOC-001, DOC-002 | Onboarding e memória de decisões | Documentação | — | README executável por pessoa nova em <30 min; ≥3 ADRs |
| I6. Observabilidade | OPS-003 | Enxergar falhas em campo | Operações | I1 | Logs estruturados nos pontos hoje silenciosos; crash reporting com consentimento |
| I7. Cofre criptografado | SEC-002, SEC-004 | Confidencialidade real em repouso | Segurança | I3 | Arquivos do Cofre ilegíveis sem chave (teste); backup excluído; Lixeira em storage privado |
| I8. Arquitetura testável (fase 1) | ARQ-001, ARQ-002, ARQ-003 | Desacoplar UI de data/DI/tema | Fundamentos | I1 | 0 imports UI→data; 0 `getIt` em widgets; troca de tema sem rebuild manual |
| I9. Acessibilidade e favoritos | UX-001, DEBT-006 | Inclusão e fluidez | Experiência/Performance | I1 | Auditoria TalkBack sem bloqueios; favoritos O(1) por toque |

## Q2 — Estrutura

| Iniciativa | IDs | Objetivo | Eixo | Dependências | Métrica |
|-----------|-----|----------|------|--------------|---------|
| I10. Decomposição das telas | DEBT-001, ARQ-004 | Reduzir tamanho/complexidade | Fundamentos | I8 | Nenhum arquivo >400 linhas; complexidade medida e em queda |
| I11. Suporte a orientação | UX-003 | Decisão fundamentada sobre landscape/tablet | Experiência | I8 | Decisão registrada em ADR; se aprovado, telas principais sem overflow |

## Q3 — Performance estrutural

| Iniciativa | IDs | Objetivo | Eixo | Dependências | Métrica |
|-----------|-----|----------|------|--------------|---------|
| I12. Leitura via MediaStore/índice incremental | ARQ-005, PERF-001 | Abrir a biblioteca sem varrer tudo | Performance | ADR (I5), I1, I2 | Tempo até primeira grade medido antes/depois; sem varredura completa em abertura a quente |
| I13. Internacionalização | UX-002 | Preparar novos idiomas | Experiência | I10 | 100% das strings em ARB; 2º idioma validado |

## Q4 — Consolidação

| Iniciativa | IDs | Objetivo | Eixo | Dependências | Métrica |
|-----------|-----|----------|------|--------------|---------|
| I14. Design tokens | UX-004 | Eliminar cores literais | Experiência | I8 | Cores literais fora de `core/theme` reduzidas a exceções justificadas |
| Revisão pós-roadmap | todos | Refazer esta análise e comparar IDs | Governança | todas | Seção "Evolução desde a última análise" com críticos resolvidos |

## Cobertura de IDs
SEC-001…009, ARQ-001…006, DEBT-001…009, OPS-001…003, UX-001…005, PERF-001, DOC-001…004: todos alocados acima.
