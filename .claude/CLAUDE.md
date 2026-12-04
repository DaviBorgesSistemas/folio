# Instruções do projeto folio

Regras combinadas com o dono do projeto. Valem em qualquer computador.

## Como trabalhar
- Pergunta do tipo "como resolver" pede só explicação: não editar arquivos.
- Não fazer commit nem push sem pedido explícito. Frases vagas ("manda a ver", "continue") não autorizam.
- A cada item tratado, atualizar juntos: `docs/ACTION_PLAN.md`, `docs/PONTUACAO_E_PENDENCIAS.md`, `docs/TECH_DEBT_REGISTER.md` e `CHANGELOG.md`.
- Testes guiados no aparelho: o dono executa e Claude escreve o roteiro (passo, resultado esperado, o que anotar se falhar). Ver seção 2 de `docs/PROXIMOS_PASSOS.md`.
- Nunca rodar `flutter test integration_test` em aparelho com dados reais: desinstala o app e apaga o Cofre. Usar emulador.

## Ao terminar todas as pendências
Apagar os markdowns de avaliação/acompanhamento criados desde a avaliação do projeto (decisão de 2026-12-04):

- Apagar: `docs/ACTION_PLAN.md`, `docs/ARCHITECTURAL_REVIEW.md`, `docs/EXECUTIVE_SUMMARY.md`, `docs/IMPROVEMENT_ROADMAP.md`, `docs/SECURITY_REPORT.md`, `docs/TECH_DEBT_REGISTER.md`, `docs/PONTUACAO_E_PENDENCIAS.md`, `docs/PROXIMOS_PASSOS.md` e a pasta `docs/_evidence/`.
- Provavelmente ficam (documentação do produto): `CHANGELOG.md`, `CONTRIBUTING.md`, `README.md`, `docs/ARQUITETURA.md`, `docs/adr/`, `docs/ASSINATURA_RELEASE.md`, `docs/LICENCAS_DEPENDENCIAS.md`, `docs/POLITICA_DE_PRIVACIDADE.md`.
- Essa divisão é um palpite: confirmar com o dono antes de apagar.
- Enquanto houver pendência, manter esses arquivos atualizados.

## Estado atual (2026-12-04)
- 135 testes em `flutter test`, `flutter analyze` limpo.
- Testes das telas grandes (visualizador, editor, pastas, importação, colagem) ficam para depois; dependem do ARQ-002 (injeção nas telas) e de aparelho.
- Pendências detalhadas: `docs/PROXIMOS_PASSOS.md`.
