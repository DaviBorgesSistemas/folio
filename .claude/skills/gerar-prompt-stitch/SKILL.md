---
name: gerar-prompt-stitch
description: Gera prompts em inglês para o Google Stitch (um Design System e/ou prompts de tela) para o app/tela que o usuário pedir, usando as imagens em .claude/estilo-referencia/ apenas como referência de estilo visual (paleta, tipografia, densidade, tom), nunca como conteúdo/domínio. Use quando o usuário pedir "prompt do Stitch", "criar tela no estilo de referência" ou equivalente.
---

# Gerar Prompt Stitch

Gera prompt(s) em **inglês**, prontos para colar no Google Stitch, para a tela ou app descrito na conversa. O conteúdo (domínio, campos, fluxo) vem do pedido do usuário; o estilo visual vem das imagens de referência — nunca o inverso.

## Regra central

As imagens em `.claude/estilo-referencia/` são referência de **estilo**, não de **conteúdo**. Extraia apenas:

- Paleta (primária, secundária, semânticas, fundos) — valores hex aproximados.
- Tipografia (família, pesos, escala de tamanhos).
- Estilo de ícones (traço/preenchido, espessura).
- Densidade e espaçamento.
- Cantos, bordas, sombras.
- Tom geral (corporativo, lúdico, minimalista…).

Nunca copie: domínio, textos, nomes de entidades, layout de tela específico ou navegação das imagens.

## Passos

1. **Entender o pedido.** Identifique tela/app, plataforma (mobile 375x812 por padrão; pergunte só se houver dúvida real), público e dados reais. Se faltar conteúdo essencial (campos, ações, estados), pergunte antes — não invente domínio. Se o projeto já tem protótipo HTML, leia-o: cores, textos e dados reais dele têm prioridade sobre suposições.

2. **Ler a referência.** Liste `.claude/estilo-referencia/` e leia só arquivos de imagem. Há muitas imagens: leia **até 6, escolhendo variedade** (telas diferentes, claro/escuro se houver); leia mais só se o estilo estiver ambíguo. Se a pasta estiver vazia, avise e pergunte se quer adicionar imagens ou descrever o estilo em palavras.

3. **Compor.** Siga a estrutura dos exemplos reais do repo — `projects/fila/gymtag/STITCH-PROMPTS.md` é o modelo (há também `folio/` e `Anagennesi/`). Leia um deles antes de escrever. Estrutura:
   - **Design System** (colar primeiro): visão do app, LOOK & FEEL, COLORS (hex), TYPOGRAPHY, SHAPE & ELEVATION, COMPONENTS, tom. Escrito como direção de design, não como descrição das imagens.
   - **Prompt de tela** (um por tela): objetivo da tela, conteúdo real, estados (vazio/carregando/erro quando relevantes), layout; repete o essencial do estilo para funcionar isolado.
   - Idioma do texto da interface: informe explicitamente (ex.: "all UI text in Brazilian Portuguese").

4. **Entregar.** Cada prompt em seu próprio bloco de código, rotulado. Se o pedido for "um prompt só", entregue Design System + tela num bloco. Não salve em arquivo a menos que o usuário peça; se pedir, o lugar padrão é `STITCH-PROMPTS.md` na pasta do projeto, no formato dos exemplos.

5. **Checagem final** antes de enviar: nenhum nome/texto das imagens de referência vazou? Todo hex vem das imagens ou do protótipo do projeto? O prompt funciona colado sozinho?
