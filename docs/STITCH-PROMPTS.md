# Folio — Prompts Stitch

Prompts em inglês para o Google Stitch que reproduzem o app Flutter **como está finalizado**: mesmas cores, fonte, medidas, textos e estados. O protótipo [folio.html](folio.html) mostra as mesmas telas funcionando (abra com `#pastas` no fim do endereço para pular o onboarding). Todos os textos da interface ficam em português do Brasil, exatamente como no app.

**Como usar:** cole primeiro o **Design System** em um projeto novo do Stitch, depois gere uma tela por vez. Cada prompt de tela repete o essencial para funcionar isolado. Gere em **mobile**, tema **escuro** (o claro está no último prompt).

| # | Tela | Estados e camadas |
|---|---|---|
| 0 | Splash | — |
| 1 | Boas-vindas | Aviso de acesso negado |
| 1b | Permissão | Folha "Por que precisamos dessa permissão?" |
| 1c | Ajustes do Android | Chave desligada e ligada |
| 2 | Leitura | Procurando, lendo, concluída, erro |
| 3 | Pastas | Menu, busca, lista, carregando |
| 3b | Todos os arquivos | Agrupado por dia, seleção |
| 3c | Novo álbum e importação | Diálogo, escolha de pasta |
| 4 | Dentro da pasta | Menu, seleção, "Mais", busca, vazia |
| 4b | Folhas compartilhadas | Ordenar, colunas, excluir, informações da seleção |
| 5 | Visualizador | Menu "Mais", informações |
| 5b | Copiar, mover, renomear | Avisos |
| 5c | Slideshow e vídeo | Intervalo, parado |
| 6 | Editor | 5 abas, descartar |
| 7 | Colagem | — |
| 8 | Lixeira | Menu, seleção, confirmações, vazia |
| 9 | Cofre | Criar PIN, desbloquear, grade, vazio |
| 10 | Definições | Folha de tema |
| 11 | Tema claro | Pastas e Definições |

---

## Design System (colar primeiro)

```
Create a mobile design system for "Folio", a LOCAL photo and video gallery app for Android. It reads the media on the phone, groups it by folder, has a viewer, a built-in image editor, a trash bin and a PIN-protected vault. Primary theme is dark; a light theme also exists. Portrait 390x844. All UI text in Brazilian Portuguese.

LOOK & FEEL: Material 3 tonal dark scheme with frosted GLASS layers. Calm, premium, content-first. Behind every screen there is a near-black background with three very soft radial glows: violet at the top-left, pink on the right at about 28% height, teal at the bottom-left. Cards, bars, sheets and dialogs are translucent glass with background blur and a thin 1px light border. Large rounded shapes everywhere. No bottom navigation bar anywhere in the app.

COLORS, dark (use exactly)
- Background: #121318. Photo stage (viewer, editor, vault viewer): #0A0A0B. Editor chrome: #121318 with 1px #26272E borders.
- Surface: #1E1F25. Raised surface: #292A31. Outline: #44454F.
- Text: #E3E1E9. Muted text: #C5C5D0.
- Accent (periwinkle): #BFC2FF. Text on accent: #272A78 (large primary buttons use #4A4E83).
- Secondary container: #3F4165 with #DFE0FF.
- Danger: #FFB4AB; destructive button fill #FFB4AB with text #690005.
- Glows: rgba(122,128,255,.34) violet, rgba(255,128,190,.20) pink, rgba(60,200,210,.20) teal.
- Glass: fill rgba(255,255,255,.07), border rgba(255,255,255,.14), blur 22px. Floating bars, sheets and dialogs use a denser fill rgba(34,35,44,.62). Anchored menus use rgba(34,35,44,.94).
- Progress track #27272D. Idle dot #2C2C32.

COLORS, light: background #E6E5F2, surface #FFFFFF, raised #EDEDF6, outline #C6C5D0, text #1B1B21, muted #5B5C69, accent #4F55C7 with white text, secondary container #E1E0FF / #1A1C5C, danger #BA1A1A, glass fill rgba(0,0,0,.06) with border rgba(0,0,0,.12), bar fill rgba(255,255,255,.85), glows slightly stronger.

TYPOGRAPHY: Plus Jakarta Sans only. Main screen titles 34px extra-bold (800). Hero headline 32px/800. Top-bar titles 20px bold with a 13px muted second line. Big numbers 64px/800 with tabular numerals. Sheet and dialog titles 22px/800. Body 15-16px. Buttons 17-18px bold. Bottom-bar labels 11px.

SHAPES
- Primary button: full width, 56px, fully rounded (28px), solid accent. Text button below it: transparent, accent text, same size.
- Glass card radius 28px. Folder cover mosaic: 2x2 photos, 2px gaps, 20px outer corners.
- Photo tile: square, 12px radius, 4px gaps.
- Floating action bar: glass, 68px tall, 28px radius, 14px from the left, right and bottom edges; items are a 24px icon above an 11px semibold label; disabled items at 45% opacity; delete in danger color.
- Anchored menu: 236px wide, 24px radius, 52px rows, 22px icon, 16px gap, 16px semibold label.
- Bottom sheet: glass, 28px top radius, padding 28/24. Dialog: glass, 28px radius, 24px padding and side margin, pill actions 48px (neutral rgba(255,255,255,.10), primary accent).
- Radio row: 52px, 17px semibold label, 30px circle on the right; selected = accent text and accent circle with a check.
- Selection check: 24px circle; unselected = 2px white border over 35% black; selected = accent fill with check. Selected photos dim to 60%.
- Toast: floating pill 48px, light fill #E3E1E9 with dark text 14px semibold, optional "Desfazer" mini pill (36px, text #3B3E8F).
- Loading indicator: three 8px dots pulsing to accent with a soft glow, one after another.
- Switch: Material 3, accent track when on.

ICONS: Material outlined icons, 24px.

APP MARK: a small stack of three rounded photo cards fanned out; the front card is pale lavender with an orange-coral sun and two layers of violet-indigo mountains, with a soft violet shadow.

PHOTO CONTENT: stylized landscapes and abstract scenes in rich gradients (sunset peach to coral, deep blue dusk with a pale moon, golden hour with terracotta hills, aqua-pink pastel sky, dark teal night, violet-magenta, teal to blue), with rolling hills, city skylines with lit windows, or translucent overlapping circles. No people.

TONE: quiet and confident; the interface steps back and lets the photos lead.
```

---

## 0. Splash

```
Design the SPLASH screen of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system: background #121318 with soft violet, pink and teal glows, text #E3E1E9, muted #C5C5D0, accent #BFC2FF, Plus Jakarta Sans. No buttons.

Centered vertically and horizontally:
1. The app mark (fanned stack of three rounded photo cards, front one with a coral sun and violet mountains), 35% of the screen width.
2. 20px below: wordmark "Folio" 38px extra-bold, letter-spacing -1.5px.
3. 12px below: "Sua galeria, organizada" 15px regular muted.
4. 56px above the bottom: three 8px dots (#2C2C32), one of them lit in accent with a glow.

Motion note: the mark scales in from 72%, then name and tagline fade up one after the other; the dots fade out before leaving.
```

---

## 1. Boas-vindas

```
Design the WELCOME screen of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system: background #121318 with soft glows, glass cards, accent #BFC2FF, Plus Jakarta Sans.

Top to bottom:
1. App bar 64px: a 36px glass rounded square (12px radius) with a small accent album/book icon, then "FOLIO" 20px extra-bold.
2. A glass card with 46px side margins and 16px padding: header row with an accent folder icon, bold "WhatsApp" and muted "1500" on the right; under it a 3x2 mosaic of square photos (20px radius, 12px gaps). Overlapping its bottom-right corner, an accent pill badge with a folder-star icon and bold dark text "8 pastas encontradas".
3. Flexible space, then headline in two lines "Suas fotos,\nseparadas por pasta" 32px extra-bold.
4. Muted 16px: "O Folio lê as imagens do seu celular e mostra cada pasta em um só lugar."
5. Three rows, each with a 20px tinted accent circle with a check and 16px text: "Encontra todas as pastas com imagens", "Mostra quantas imagens há em cada uma", "Não apaga nem move nada sem você pedir".
6. Primary button with a photo-library icon: "Permitir acesso às fotos".
7. Text button in accent: "Agora não". Bottom margin 56px.

Second frame: the same screen with a floating glass snackbar at the bottom (36px red-tinted circle with "!") reading "Sem acesso às fotos, o Folio não consegue listar as pastas".
```

---

## 1b. Permissão de acesso a todos os arquivos

```
Design the PERMISSION screen of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. Padding 64px top, 24px sides. Show TWO frames.

FRAME A:
- A glass card (16px padding) that mimics a system page: row with a back arrow and bold "Permissões"; row with the 44px app mark and bold 18px "Folio"; a raised row (#292A31, 16px radius) "Acesso para gerenciar todos os arquivos" with a switch turned OFF on the right.
- Flexible space.
- Headline 26px extra-bold: "Habilite a permissão de acesso a todos os arquivos para explorar o Folio!"
- Muted 16px: "A permissão de Acesso a Todos os Arquivos é necessária para acessar fotos e vídeos no seu dispositivo. Conceda esta permissão ao Folio para assegurar o uso normal do app."
- Primary button "Vá agora". Accent text button "Sobre esta permissão".

FRAME B — bottom sheet over the screen (glass, 24px top radius): centered 40px accent lock icon; centered title 22px/800 "Por que precisamos dessa permissão?"; muted 16px paragraphs: "Devido às restrições do sistema, o Android 11 e versões superiores exigem \"Acesso a todos os arquivos\" para listar as fotos e vídeos no seu dispositivo." (quoted phrase in accent semibold); "1. Esta permissão será usada somente para acessar fotos e vídeos no seu dispositivo e não permitirá que tenhamos acesso aos seus dados privados, garantindo a segurança de dados no seu dispositivo." (from "não permitirá" on, accent bold); "2. \"Acesso a todos os arquivos\" também é bastante considerado pelo Google. Qualquer app que solicite esta permissão precisa passar por um processo de avaliação rigoroso antes de ser disponibilizado no Google Play."; primary button "Vá agora".
```

---

## 1c. Ajustes do Android (tela do sistema)

```
Design an ANDROID SYSTEM SETTINGS screen (mobile 390x844, Brazilian Portuguese). This is NOT the Folio design system: pure black background, Roboto, system look.
- Back arrow at the top-left.
- Large title 34px regular white: "Acesso a todos os arquivos".
- A rounded row (#262626, 28px radius): "Acesso para gerenciar todos os arquivos" with a system switch.
- Small grey text: "Permitir que o app leia, modifique e exclua todos os arquivos deste dispositivo ou de qualquer volume de armazenamento conectado. Se a permissão for concedida, o app poderá acessar arquivos sem nenhum aviso prévio."
Two frames: switch off, and switch on in light blue #8AB4F8.
```

---

## 2. Leitura

```
Design the SCANNING screen of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. 24px padding. Show FOUR frames.

FRAME A — mid-scan:
- Accent bold 14px "Lendo seu celular".
- Number 64px/800 tabular "1.698".
- Muted 16px "imagens encontradas em 5 pastas".
- Progress bar 8px, track #27272D, accent fill 43%; muted caption "43% concluído".
- A tall glass card filling the space: rows with a 22px accent check, folder name 16px semibold and muted count on the right, thin dividers: WhatsApp 1.335, Screenshots 187, Ux 91, Pins 64. Last row "Downloads" shows three tiny pulsing dots instead of the check and an accent count "21…".
- Primary button disabled (55% opacity) "Lendo…".

FRAME B — preparing: number "0", "imagens encontradas", empty bar, "Procurando pastas…", and inside the card, centered, the three pulsing dots with "Procurando suas pastas de imagens". Button "Lendo…".

FRAME C — done: "10.917", "imagens encontradas em 8 pastas", bar 100%, "100% concluído", all 8 rows checked (WhatsApp 1.335, Screenshots 187, Ux 91, Pins 64, Downloads 38, Thing 12, WhatsApp Documents 2, Camera 9.188), button enabled "Ver pastas encontradas".

FRAME D — error, content centered vertically and left aligned: title 26px/800 "Permissão necessária", muted "O acesso aos arquivos foi negado. Permita o acesso para o Folio listar as pastas.", primary button "Permitir acesso".
```

---

## 3. Pastas (tela inicial)

```
Design the FOLDERS home screen of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. No bottom navigation, no floating action button, no chips. Show FOUR frames.

FRAME A — grid:
- App bar 72px: title "Pastas" 34px/800; icon buttons on the right: search, trash, vertical dots.
- Muted 16px line (24px sides): "10.917 imagens · 8 pastas".
- Two-column grid (20px sides, 12px gaps) of GLASS cards 225px tall (padding 8/8/12): square 2x2 photo mosaic centered, then name 16px bold and "N imagens" muted 14px. First card "Favoritas, 24 imagens" with a small round dark badge with an accent heart at the bottom-left of the mosaic. Then Camera 9.188, WhatsApp 1.335, Screenshots 187, Ux 91, Pins 64, Downloads 38, Thing 12, WhatsApp Documents 2.

FRAME B — menu bottom sheet (glass, 28px top radius), rows at least 56px with a 26px icon, 20px gap, 17px semibold label, groups split by a thin divider:
Group 1: image "Alternar para a exibição de todos os arquivos", sort "Ordenar por", columns "Colunas exibidas", list "Ver como lista".
Group 2: trash "Lixeira", lock "Cofre", folder-plus "Crie um novo álbum".
Group 3: gear "Definições".

FRAME C — search: the search icon sits in a glass circle and turns accent; the summary line is replaced by a 48px glass pill field with text "what" and an X button; grid shows only WhatsApp and WhatsApp Documents. Empty variant: centered muted "Nenhuma pasta encontrada".

FRAME D — list view: rows with a 104px square cover (28px radius), name 22px/800, count 18px muted, and a chevron on the right.
```

---

## 3b. Todos os arquivos

```
Design the ALL FILES screen of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. Show THREE frames.

FRAME A: app bar 72px with title "Folio" 34px/800 and icons search, trash, vertical dots. Photos from every folder in a 3-column grid (12px sides, 4px gaps, 12px radius) grouped by day with headers 22px/800: "Hoje", "Ontem", "02/12/2026". One tile is a video with a white play-circle at the bottom-left.

FRAME B — selection: app bar with X and "3 selecionado(s)" 24px/800; each tile has a selection circle at the TOP-RIGHT; floating glass bar with three actions: "Compartilhar", "Favoritar", "Excluir" (danger).

FRAME C — menu sheet: "Alternar para a exibição de álbuns", "Ordenar por", "Colunas exibidas", "Visualização mensal"; divider; "Lixeira", "Cofre", "Selecione"; divider; "Definições".
```

---

## 3c. Novo álbum e importação

```
Design the NEW ALBUM flow of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. Show THREE frames.

FRAME A — dialog over the dimmed folders screen: glass dialog, title "Novo álbum", pill input (filled rgba(255,255,255,.10), 2px accent focus ring) with hint "Insira um nome", pills "Cancelar" and "OK" (accent).

FRAME B — import screen: header 72px with back arrow and a tappable title "Camera" 24px/800 with an accent drop-down arrow. 3-column grid grouped by day ("Hoje", "Ontem"); on the first header, at the right, an accent bold "Selecione" button (select all). Every tile has a selection circle at the top-right; 4 selected. Bottom glass panel (28px radius, 24px padding): "4 selecionado(s)" 24px/800 and a primary button "Importar".

FRAME C — source picker (title arrow pointing up): list of folders, each with an 84px rounded thumbnail (20px radius), name 18px bold and muted count.
```

---

## 4. Dentro da pasta

```
Design the FOLDER CONTENTS screen of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. Show FIVE frames.

FRAME A — normal: app bar 64px with back arrow, two-line title "WhatsApp" 20px bold / "1.335 imagens" 13px muted, search icon and vertical dots. 3-column grid, 8px sides, 4px gaps, 12px radius, 18 stylized photos; three have a small filled accent heart at the bottom-right.

FRAME B — anchored menu under the dots (236px, 24px radius): "Selecionar", "Ordenar por", "Renomear", "Bloquear", "Slideshow", "Colunas exibidas".

FRAME C — selection: app bar with X, "3 selecionadas", a select-all icon and dots. Selection circles at the TOP-LEFT, selected photos at 60%. Floating glass bar (68px) with four actions: "Compartilhar", "Favoritar", "Excluir" (danger), "Mais" (horizontal dots).

FRAME D — "Mais" menu opening above the bar: "Copiar para", "Mover para", "Favorito", "Colagem", "Informações". Variant with a single photo selected: "Copiar para", "Mover para", "Renomear", "Favorito", "Editar", "Definir como", "Informações".

FRAME E — search: the app bar becomes a 48px glass pill with a magnifier, text "IMG_4" and a clear button, followed by a "Cancelar" text button. Each tile shows the file name on a dark strip at the bottom with the matching part highlighted in accent. Empty variant: "Nenhuma imagem encontrada". Empty folder variant: "Esta pasta está vazia."
```

---

## 4b. Folhas compartilhadas

```
Design four bottom sheets of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system, each glass with 28px top radius over a dimmed photo grid.

1. "Ordenar por": radio rows "Data de criação" (selected), "Nome", "Tamanho", "Última modificação"; divider; "Ascendente", "Decrescente" (selected); pills "Cancelar" and "OK" aligned right.
2. "Colunas exibidas": radio rows "2 colunas", "3 colunas" (selected), "4 colunas", "5 colunas", "6 colunas".
3. Delete: title 22px/800 "Você realmente deseja excluir os arquivos?", a 56px accent pill "Mover para a Lixeira" and a 56px neutral pill with danger text "Excluir permanentemente".
4. "Informações" for a multiple selection: rows with a bold 104px label column: "Imagens" 3 imagens; "Tamanho" 2,4 MB; "Período" 12/11/2026 a 06/12/2026.

Also a toast frame: pill "3 imagens excluídas" with a "Desfazer" button, above the bottom bar.
```

---

## 5. Visualizador

```
Design the PHOTO VIEWER of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. Stage #0A0A0B, photo contained and centered, never cropped. No previous/next arrows (the user swipes). Show THREE frames.

FRAME A:
- Top bar 72px floating over the photo with a black-to-transparent gradient: back arrow; two-line title "Hoje 14:32" 20px bold / "3 de 48" 13px muted; icon buttons: rotate 90°, heart (filled accent when favorite), info.
- Floating glass action bar (68px, 28px radius, 14px margins) with five items: share "Compartilhar", lock "Bloquear", trash "Excluir" (danger), magic wand "Editar", vertical dots "Mais".

FRAME B — "Mais" menu opening above the bar, right aligned: "Renomear", "Slideshow", "Copiar para", "Mover para", "Abrir com", "Imprimir", "Definir como".

FRAME C — "Informações" bottom sheet: rows with bold 104px labels and muted values: "Nome" IMG_4821.jpg; "Caminho" /storage/emulated/0/Pictures/WhatsApp; "Tamanho" 412,5 KB; "Resolução" 1200 × 675 (0,8 MP); "Última modificação" 06/12/2026 14:32; "Data de criação" 18/03/2025 09:14; full-width accent button "OK".
```

---

## 5b. Copiar, mover e renomear

```
Design overlays for the viewer of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system.

FRAME A — "Mover para" bottom sheet (glass, up to 85% height): title 22px/800 with a close X at the right. First row: 84px rounded tile with a folder-plus icon and "Crie um novo álbum". Then folders with an 84px thumbnail (20px radius), name 18px bold and muted count. Two folders share a name, so each shows its location in small muted text, e.g. "Pictures" and "DCIM". Variant titled "Copiar para".

FRAME B — "Renomear" dialog: pill input holding "IMG_4821" selected, with the suffix ".jpg" outside the editable part, accent focus ring; pills "Cancelar" and "OK". Error variant under the input in danger color: "Nome inválido: não use / \ nem deixe vazio".

FRAME C — toasts: "Movida para Camera", "Adicionada às favoritas", and "Movida para o Cofre" with a "Desfazer" button.
```

---

## 5c. Slideshow e vídeo

```
Design slideshow and video states of the "Folio" viewer (mobile 390x844, dark, Brazilian Portuguese), Folio design system, stage #0A0A0B. Show FOUR frames.

FRAME A — "Intervalo do slideshow" dialog: a round 44px minus button, a dark pill showing "3 s" (24px/800 number), a round plus button; two equal-width pills "Cancelar" and "OK".
FRAME B — slideshow running: only the photo, full screen, no bars and no buttons.
FRAME C — slideshow stopped by a touch: bars are back and a centered ORANGE pill (#FF9500, white bold 18px, info icon) says "O slideshow parou".
FRAME D — video paused: video frame contained with a large white 64px play-circle in the center, same top bar and action bar.
```

---

## 6. Editor

```
Design the IMAGE EDITOR of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. Top to bottom: top bar 64px (#121318), image stage (#0A0A0B, 12px padding), tool panel (196px, #121318, 1px #26272E top border, 16px sides, 20px top), tab bar (72px). Same photo in every frame (dusk city skyline with lit windows and pale moon).

Top bar: X button; "Editar" 22px bold; outlined "Restaurar" button (44px, 16px radius); accent pill "Salvar" 18px bold.
Tabs: 26px icon over 14px semibold label, selected in accent: "Cortar", "Filtros", "Ajustes", "Desenhar", "Texto".

FRAME 1 — Cortar: the whole photo with a draggable crop frame: area outside darkened 65%, thin white border, rule-of-thirds grid, thick white L-shaped corner handles; in "Livre" mode also short handles at the middle of each side. Panel: scrollable chips "Original", "Livre", "1:1", "4:5" (selected: fill #4A4A78, accent text), "3:4", "16:9", "9:16"; chips with icons "Esquerda", "Direita", "Espelhar"; muted note "Arraste a moldura e os cantos para cortar manualmente."

FRAME 2 — Filtros: horizontal row of 76px thumbnails with 26px radius, 2px accent border on the selected one, label below: "Original", "Vívido", "Quente", "Frio", "P&B", "Sépia", "Dramático". Stage photo with 24px rounded corners showing the filter.

FRAME 3 — Ajustes: chips "Brilho" (selected), "Contraste", "Saturação", "Calor"; slider from -100 to 100 with the value "35" on the right.

FRAME 4 — Desenhar: seven round color dots (white selected with white ring, #121212, #FF5A5F, #FFC043, #BFC2FF, #4D8DFF, #C05CFF) followed by an undo button; slider labeled "Espessura". Two smooth hand-drawn strokes on the photo.

FRAME 5 — Texto: rounded input "Digite o texto" (value "Boa noite") and accent pill "Adicionar"; color dots followed by a round dark-red trash button; slider "Tamanho". The text "Boa noite" in extra-bold white with a soft shadow inside a dashed accent pill-shaped selection outline.

Extra frame — dialog over the editor: "Descartar alterações?", "As edições feitas nesta imagem serão perdidas.", pills "Cancelar" and "Descartar" (danger fill, text #690005).
```

---

## 7. Colagem

```
Design the COLLAGE screen of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. App bar with back arrow and "Colagem" 20px bold. Centered, a square white canvas with 4px white gaps holding 4 photos in a 2x2 grid. At the bottom a full-width 56px accent pill "Salvar colagem". Second frame: 9 photos in 3x3 with the muted line above "Usando as 9 primeiras imagens."
```

---

## 8. Lixeira

```
Design the TRASH screen of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. Show FOUR frames.

FRAME A: app bar with back arrow, "Lixeira" 20px bold and 13px muted "12 imagens · apagadas após 30 dias", vertical dots. 3-column grid. Anchored menu variant: "Selecionar", "Restaurar tudo", "Esvaziar lixeira".
FRAME B — selection: X, "2 selecionadas", select-all icon; selection circles top-left; floating glass bar with "Restaurar" and "Excluir" (danger).
FRAME C — dialogs: "Excluir permanentemente?" / "As 2 imagens serão excluídas para sempre." / "Cancelar", "Excluir". And "Esvaziar lixeira?" / "As imagens serão excluídas para sempre." / "Cancelar", "Esvaziar".
FRAME D — empty: centered 48px accent trash icon, "A lixeira está vazia" 18px bold, muted "As imagens excluídas aparecem aqui e podem ser restauradas."
```

---

## 9. Cofre

```
Design the VAULT screens of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. Show FIVE frames.

PIN screen layout: header with "Cofre" 28px/800 followed by a small 8px accent dot, and a "Fechar" text button on the right; a 96px circle (#3F4165) with a 48px icon (#DFE0FF); title 20px/800; row of 18px PIN dots (#2C2C32, filled = accent); error line in danger color; numeric keypad with large 32px bold digits without button backgrounds, 76px rows, backspace at the bottom-right.

FRAME A — create: lock icon, "Crie um PIN de 4 dígitos", bold 13px warning "Atenção: o PIN não pode ser recuperado e desinstalar o app apaga para sempre os arquivos do Cofre. Faça cópia do que for importante.", segmented button "4 dígitos" (selected) | "6 dígitos" | "8 dígitos". Variants: "Confirme o PIN" and the error "Os PINs não coincidem. Tente de novo."
FRAME B — unlock: fingerprint icon, "Utilize PIN ou impressão digital", and a 40px accent fingerprint button under the keypad.
FRAME C — locked out: same as B with "Muitas tentativas. Tente de novo em 30 s".
FRAME D — vault grid: back arrow, "Cofre" / "5 imagens", 3-column grid. Selection variant with a floating glass bar holding a single action "Desbloquear" (open lock).
FRAME E — empty: 48px accent lock, "O Cofre está vazio", muted "Use \"Bloquear\" ao abrir uma imagem para escondê-la aqui. Desinstalar o app apaga os arquivos do Cofre."
```

---

## 10. Definições

```
Design the SETTINGS screen of "Folio" (mobile 390x844, dark, Brazilian Portuguese), Folio design system. App bar with back arrow and "Definições" 22px/800. A single glass card (16px side margins, 28px radius) with rows at least 72px, 26px icon, 20px gap, title 17px semibold, subtitle 14px muted:
1. contrast icon "Tema" / "Seguir sistema", chevron.
2. play "Reproduzir vídeos automaticamente", switch off.
3. chat "Mostrar mídia baixada auto pelo WhatsApp" / "Sem stickers/status incluídos", switch off.
4. trash "Mover para a Lixeira" / "Arquivos podem ser restaurados da Lixeira", switch on.
5. bug "Enviar registro de erros" / "Fica só no aparelho; você escolhe se compartilha", chevron.

Second frame — bottom sheet "Escolha o tema do app" with 60px rows "Seguir sistema" (selected, accent text and filled check circle), "Clara", "Escura".
```

---

## 11. Tema claro

```
Design the LIGHT THEME of "Folio" (mobile 390x844, Brazilian Portuguese): lavender background #E6E5F2 with soft violet, pink and teal glows; text #1B1B21; muted #5B5C69; accent #4F55C7 with white text; glass fill rgba(0,0,0,.06) with 1px border rgba(0,0,0,.12); floating bars and sheets rgba(255,255,255,.85); Plus Jakarta Sans.
Show two frames with the same layout as the dark versions:
A) "Pastas" home: 34px title, icons search, trash, dots; "10.917 imagens · 8 pastas"; two-column glass folder cards with 2x2 mosaics, "Favoritas" first with a white round heart badge.
B) "Definições": glass card with the five settings rows.
```

---

## Notas de fidelidade

- **Sem navegação inferior.** A navegação é por pilha (voltar), pelo menu de Pastas e pelas barras flutuantes de cada tela. Não deixe o Stitch criar tab bar nem FAB.
- **Um só acento** (`#BFC2FF` no escuro, `#4F55C7` no claro). Vermelho só para excluir e descartar. A única exceção é o aviso laranja do slideshow parado. Os brilhos de fundo são os únicos degradês, além da sombra do topo no visualizador.
- **Visualizador e editor são sempre escuros.**
- **Nomes de pastas** como "Camera", "Screenshots" e "WhatsApp Documents" são nomes reais do Android, por isso ficam em inglês.
- **Ainda indisponíveis no app** (aparecem nos menus e só mostram um aviso): "Definir como" e "Bloquear" dentro de uma pasta. "Bloquear" no visualizador funciona e leva ao Cofre.
- **Gestos que o Stitch não desenha:** puxar a lista para reler o aparelho (Pastas, pasta, todos os arquivos, Lixeira e Cofre), arrastar para trocar de foto e pinça ou toque duplo para ampliar.
