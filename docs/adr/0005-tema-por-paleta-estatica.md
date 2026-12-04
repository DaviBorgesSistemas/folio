# ADR 0005 — Tema por paleta estática (`AppColors`)

**Status:** Aceita, a substituir (ARQ-003).

## Contexto

O app tem tema claro, escuro e "seguir o sistema", com um fundo próprio (`AppBackground`) desenhado por `CustomPaint`. As telas foram escritas lendo cores de uma classe própria, e não do `Theme` do Flutter.

## Decisão

- `lib/core/theme/app_colors.dart` expõe cores como getters estáticos que dependem de um modo global (`AppColors.setDark`).
- `lib/app.dart` define o modo antes de reconstruir e, na troca de tema, marca todos os elementos como sujos (`_markDirty`) para forçar o rebuild da árvore.
- `buildTheme` monta o `ThemeData` a partir dessa paleta.

## Consequências

- Troca de tema imediata, sem alterar cada tela.
- O rebuild forçado é frágil. Um widget `const` ou um `CustomPaint` que não repinta mantém a cor antiga. Isso já causou um bug: o fundo continuava escuro no tema claro, e a correção foi fazer o painter receber o modo e comparar no `shouldRepaint`.
- As telas não usam `Theme.of(context)`, então não dá para testar nem pré-visualizar um tema isolado.
- Evolução prevista: migrar para `ThemeExtension` e ler cores pelo contexto, removendo o rebuild manual.
