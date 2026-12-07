# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/). Versionamento `MAJOR.MINOR.PATCH+build`, o mesmo de `pubspec.yaml`.

## [Não lançado]

### Segurança
- Release: o Gradle assina com a chave de `android/key.properties` quando ela existe. Sem ela, usa a chave de debug e avisa; com `FOLIO_REQUIRE_SIGNING=1` o build falha. Falta gerar a keystore (veja `docs/ASSINATURA_RELEASE.md`). SEC-003.
- Cofre: o PIN agora é guardado com PBKDF2-HMAC-SHA256 (100 mil voltas) em vez de um SHA-256 simples. PINs antigos continuam funcionando e são migrados no primeiro acerto. SEC-001.
- Cofre: depois de 4 erros seguidos, cada novo erro gera espera (30 s, dobrando até 1 h). O contador fica salvo, então reiniciar o app não o zera. A tela mostra a contagem regressiva e bloqueia o teclado.

- Nomes de arquivo e de álbum são validados na camada de dados (sem `/`, `\`, `.`, `..`, vazio ou mais de 255 bytes); o diálogo de nome mostra o erro no campo. SEC-007.
- Android: removidas as permissões `ACCESS_MEDIA_LOCATION` e `READ_MEDIA_VISUAL_USER_SELECTED`, que nada usava. SEC-009 (parcial).

### Corrigido
- Visualizador: "Abrir com" sempre respondia "Nenhum app para abrir este arquivo". O `open_filex` exigia `READ_MEDIA_IMAGES`, removida em SEC-009. Agora o seletor do Android é aberto por código próprio (canal `br.com.dcbsys.folio/open`) e o pacote saiu. Falta conferir no aparelho.
- Testes: +50 de unidade e widget (formatação, tipos de mídia, configurações, onboarding, matrizes de cor do editor, controllers de varredura e permissão, botões, diálogos, folha de exclusão, tela de Definições) e +7 de integração (PIN real, Cofre, favoritos, log, miniatura JPEG, limpeza do cache). Total: 135 em `flutter test`.
- Tela de criar PIN estourava 116 px na vertical em celular de 360×800 depois do aviso de perda do Cofre ficar mais longo; o conteúdo agora rola quando falta espaço. Achado por teste de widget.
- Miniaturas de foto em JPEG (qualidade 85) em vez de PNG, ~10x menores; formatos com transparência seguem em PNG. DEBT-007.
- Definições: "Enviar registro de erros" compartilha o `folio.log` (só se o usuário escolher). OPS-003.
- Acessibilidade: testes automáticos de alvo de toque (48 dp), rótulos e contraste 4,5:1 nos dois temas. UX-001.
- Permissões: removidas `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO` e `READ_MEDIA_AUDIO` (também as que as bibliotecas traziam, por `tools:node="remove"`) e o pacote `photo_manager`, que só servia para avisar o MediaStore (agora feito pelo `MediaSync`). SEC-009.
- Acessibilidade: rótulos e papéis para leitores de tela no PIN (teclado e pontos), miniaturas, álbuns, barras de ação e botões de diálogo. UX-001 (parcial).
- Log local de erros (`AppLog`, `folio.log` no armazenamento privado, 256 KB, sem caminhos de arquivo, nada é enviado). Os `catch` que engoliam erros em silêncio agora registram. OPS-003 (parcial).
- Lixeira: itens com mais de 30 dias são apagados ao abrir o app (`trashRetention`); a tela avisa. O Cofre não é afetado. DEBT-008.
- Favoritos: marcar, desmarcar e consultar deixou de conferir o disco arquivo por arquivo (eram 3n `exists` por toque); só `list()` confere, em paralelo. DEBT-006 (parcial).
- Mover, copiar, renomear (arquivo e álbum), excluir, restaurar e bloquear agora avisam o MediaStore (`MediaScannerConnection`, canal `br.com.dcbsys.folio/media`): a galeria do sistema deixa de listar caminhos que não existem e passa a ver os novos. ARQ-006. Falta conferir no aparelho.
- Excluir, restaurar, desfazer, bloquear e desbloquear agora avisam quando falham, em vez de não fazer nada. UX-005.
- Cache de miniaturas em disco limitado a 200 MB, com limpeza das mais antigas ao abrir o app. DEBT-007 (parcial).
- Lixeira e Cofre: um erro de leitura do índice não o zera mais. A escrita é atômica, há cópia `.bak`, índice ilegível é guardado como `.corrupt`, e arquivos que ficaram sem registro reaparecem na lista (restauram em `Pictures/Recuperados`). DEBT-002.
- Cofre: a migração da versão antiga move direto da pasta antiga para a nova. Antes, o arquivo voltava à galeria e podia ser movido o arquivo errado se o nome estivesse ocupado. DEBT-003.
- Mover e copiar imagens: confere o tamanho da cópia antes de apagar a origem, remove cópia parcial em caso de erro e reserva o nome de destino de forma exclusiva (sem corrida). DEBT-004.
- Tema claro: o fundo continuava pintado com a paleta escura ao trocar de tema, deixando textos ilegíveis.
- Tema claro: quadrados de capa vazia e círculo do coração dos Favoritos com pouco contraste.

### Alterado
- Splash: depois do primeiro uso, as fotos são lidas durante o splash e a tela de Pastas já abre preenchida. 3 testes de widget.
- Testes: unidade (repositório de varredura, leitura de pasta), widget (Pastas, álbum, Lixeira, mais um caso do splash) e integração (fluxo splash → álbum → excluir → desfazer → restaurar). Total: 162 em `flutter test` e 13 em `integration_test`.
- Puxar a lista para baixo agora relê o aparelho também no álbum, em "Todos os arquivos", na Lixeira e no Cofre (antes, só em Pastas), inclusive com a lista vazia. Desligado durante a seleção. +4 testes (166).
- `VaultPinScreen`, `VaultScreen` e `TrashScreen` aceitam o repositório por construtor (o padrão continua sendo o `getIt`), e há 5 testes de widget do PIN. ARQ-002 (parcial).
- Camadas: `SortBy`/`SortOption` foram para `folder_images/domain/entities` e as funções de tipo de mídia (`isVideoPath`…) para `core/utils/media_type.dart`, para `domain`, `data` e `shared` não dependerem de `presentation`. ARQ-001 (parcial).
- Tema claro: fundo lavanda com brilhos violeta, rosa e verde-água, baseado na paleta do tema escuro.

### Infraestrutura
- O CI e o scanner de CVE rodaram no GitHub e passaram (analyze, 80 testes, build release). O Dependabot já abre PRs. OPS-002 e SEC-008. Para o APK do CI sair assinado, criar os secrets da keystore.
- CI no GitHub Actions (`.github/workflows/ci.yml`): `flutter analyze` e `flutter test --coverage` a cada push e pull request. Ainda não foi executado no GitHub. OPS-002.
- Dependabot para pub, Gradle e as ações do CI (`.github/dependabot.yml`). SEC-008.

### Testes
- `integration_test/app_test.dart` (6 casos, em Android real): canais nativos, mover/copiar/renomear, Lixeira e abertura do app. Desinstala o app ao terminar; veja o aviso no README.
- 70 testes no total. Primeiros testes (55 casos): `test/favorites_repository_test.dart` e `test/folders_controller_test.dart` (restaurados; o do controller foi reescrito para a API atual e ganhou remoção, restauração, `reconcile` e álbuns criados), `test/trash_repository_test.dart` (Lixeira, índice corrompido, backup, órfãos, migração), `test/image_file_operations_test.dart` (mover, copiar, renomear) e `test/vault_pin_test.dart` (PBKDF2 com vetores oficiais, espera por erros, migração do PIN).

### Documentação
- `docs/folio.html` e `docs/STITCH-PROMPTS.md` refeitos para refletir o app finalizado (tema atual, Todos os arquivos, álbum novo, Lixeira, Cofre, Definições, colagem, corte manual e tema claro).
- README reescrito (requisitos, como rodar, estrutura, permissões).
- Adicionados `docs/ARQUITETURA.md`, ADRs em `docs/adr/` e este CHANGELOG.
- Adicionados `CONTRIBUTING.md`, `docs/LICENCAS_DEPENDENCIAS.md` e o rascunho de `docs/POLITICA_DE_PRIVACIDADE.md`.
- Comentários de API nas interfaces de `domain/` (favoritos, onboarding, permissão, varredura, Lixeira e Cofre).
- `description` do `pubspec.yaml` trocada pela descrição real do app.
- Adicionados os relatórios da análise arquitetural de 2026-12-04 e `docs/PONTUACAO_E_PENDENCIAS.md`.

## [1.0.0+1] — em desenvolvimento

Primeira versão funcional, ainda não publicada.

### Adicionado
- Lista de pastas reais do aparelho, com capas em mosaico, favoritas, busca, ordenação e recarregamento.
- Visualizador de imagens e vídeos, com zoom, slideshow, menu "Mais" e menus ancorados no botão.
- Editor de imagem (cortar, filtros, ajustes, desenho, texto) e colagem.
- Mover, copiar, renomear, compartilhar, exportar para PDF e imprimir.
- Lixeira própria com restauração e Cofre com PIN e biometria.
- Definições: tema claro/escuro/sistema, reprodução automática de vídeo, mídia do WhatsApp e mover para a Lixeira.
- Onboarding, tela de boas-vindas, splash e fluxo de permissão de arquivos.
