# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/). Versionamento `MAJOR.MINOR.PATCH+build`, o mesmo de `pubspec.yaml`.

## [Não lançado]

### Segurança
- Release: o Gradle assina com a chave de `android/key.properties` quando ela existe. Sem ela, usa a chave de debug e avisa; com `FOLIO_REQUIRE_SIGNING=1` o build falha. Falta gerar a keystore (veja `docs/ASSINATURA_RELEASE.md`). SEC-003.
- Cofre: o PIN agora é guardado com PBKDF2-HMAC-SHA256 (100 mil voltas) em vez de um SHA-256 simples. PINs antigos continuam funcionando e são migrados no primeiro acerto. SEC-001.
- Cofre: depois de 4 erros seguidos, cada novo erro gera espera (30 s, dobrando até 1 h). O contador fica salvo, então reiniciar o app não o zera. A tela mostra a contagem regressiva e bloqueia o teclado.

### Corrigido
- Lixeira e Cofre: um erro de leitura do índice não o zera mais. A escrita é atômica, há cópia `.bak`, índice ilegível é guardado como `.corrupt`, e arquivos que ficaram sem registro reaparecem na lista (restauram em `Pictures/Recuperados`). DEBT-002.
- Cofre: a migração da versão antiga move direto da pasta antiga para a nova. Antes, o arquivo voltava à galeria e podia ser movido o arquivo errado se o nome estivesse ocupado. DEBT-003.
- Mover e copiar imagens: confere o tamanho da cópia antes de apagar a origem, remove cópia parcial em caso de erro e reserva o nome de destino de forma exclusiva (sem corrida). DEBT-004.
- Tema claro: o fundo continuava pintado com a paleta escura ao trocar de tema, deixando textos ilegíveis.
- Tema claro: quadrados de capa vazia e círculo do coração dos Favoritos com pouco contraste.

### Alterado
- Tema claro: fundo lavanda com brilhos violeta, rosa e verde-água, baseado na paleta do tema escuro.

### Infraestrutura
- CI no GitHub Actions (`.github/workflows/ci.yml`): `flutter analyze` e `flutter test --coverage` a cada push e pull request. Ainda não foi executado no GitHub. OPS-002.
- Dependabot para pub, Gradle e as ações do CI (`.github/dependabot.yml`). SEC-008.

### Testes
- Primeiros testes (55 casos): `test/favorites_repository_test.dart` e `test/folders_controller_test.dart` (restaurados; o do controller foi reescrito para a API atual e ganhou remoção, restauração, `reconcile` e álbuns criados), `test/trash_repository_test.dart` (Lixeira, índice corrompido, backup, órfãos, migração), `test/image_file_operations_test.dart` (mover, copiar, renomear) e `test/vault_pin_test.dart` (PBKDF2 com vetores oficiais, espera por erros, migração do PIN).

### Documentação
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
