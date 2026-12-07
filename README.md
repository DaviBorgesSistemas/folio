# Folio

Galeria e gerenciador de fotos e vídeos **local** para Android, feito em Flutter. Tudo fica no aparelho: o app não usa rede nem rastreadores.

## O que o app faz

- Lista as pastas de mídia do aparelho, com capas em mosaico, busca e ordenação.
- Visualizador com zoom, slideshow e reprodução de vídeo.
- Editor de imagem: cortar, filtros, ajustes, desenho e texto (a foto original nunca é alterada).
- Colagem, favoritos, mover, copiar, renomear, compartilhar, exportar para PDF e imprimir.
- **Lixeira** própria, com restauração.
- **Cofre** protegido por PIN e biometria.
- Tema claro, escuro ou seguindo o sistema.

## Requisitos

- Flutter com Dart `^3.9.2` (`flutter --version` para conferir).
- Android SDK e um aparelho ou emulador Android. O repositório não tem projeto iOS.
- Opcional: [`rps`](https://pub.dev/packages/rps) para usar os atalhos de `rps.yaml` (`dart pub global activate rps`).

## Como rodar

```bash
flutter pub get
flutter run
```

Atalhos definidos em [rps.yaml](rps.yaml):

| Comando | O que faz |
|---|---|
| `rps get` | Baixa as dependências |
| `rps run` / `rps run:release` | Roda o app (debug / release) |
| `rps apk` | Gera o APK release ofuscado e abre a pasta (símbolos em `symbols/`) |
| `rps apk:split` | Gera um APK menor por arquitetura |
| `rps test` | Roda os testes |
| `rps analyze` | Análise estática (`flutter analyze`) |
| `rps format` | Formata o código |
| `rps clean` / `rps reset` | Limpa o build / limpa e reinstala dependências |
| `rps icons` | Gera os ícones a partir de `flutter_launcher_icons.yaml` |
| `rps splash` | Gera a splash nativa a partir de `flutter_native_splash.yaml` |

## Estrutura

```
lib/
├─ core/        tema, DI (get_it), navegação, utilitários
├─ shared/      widgets e mídia usados por várias features
└─ features/    uma pasta por funcionalidade
   ├─ folders, folder_images, viewer, editor
   ├─ favorites, trash, vault
   ├─ read_device (varredura do aparelho), permission
   └─ onboarding, welcome, splash, settings
```

Cada feature segue, quando faz sentido, `data/` (implementações), `domain/` (interfaces e casos de uso) e `presentation/` (telas e widgets). Detalhes e diagrama em [docs/ARQUITETURA.md](docs/ARQUITETURA.md).

## Testes

- `flutter test`: testes unitários (rápidos, no computador).
- `flutter test integration_test -d <id>`: testes de integração em Android real ou emulador. Veja `integration_test/app_test.dart`.

> **Cuidado:** o teste de integração **desinstala o app** ao terminar, o que apaga o PIN, as preferências e os arquivos do Cofre (armazenamento privado, sem backup). Use emulador ou um aparelho de teste. Se rodar no seu celular, desbloqueie antes as fotos do Cofre.

## Permissões Android

O app usa `MANAGE_EXTERNAL_STORAGE` para varrer pastas e mover arquivos (em Android 9 e anterior, `READ/WRITE_EXTERNAL_STORAGE`) e `USE_BIOMETRIC` para o Cofre. As permissões `READ_MEDIA_*` foram removidas. A Google restringe essa última permissão na Play Store. O motivo e a alternativa estão em [docs/adr/0002-varredura-por-sistema-de-arquivos.md](docs/adr/0002-varredura-por-sistema-de-arquivos.md).

## Documentação

| Arquivo | Conteúdo |
|---|---|
| [docs/ARQUITETURA.md](docs/ARQUITETURA.md) | Camadas, fluxo de dados, armazenamento, tema |
| [docs/adr/](docs/adr/README.md) | Decisões de arquitetura registradas |
| [docs/ASSINATURA_RELEASE.md](docs/ASSINATURA_RELEASE.md) | Como assinar o release com chave própria |
| [docs/POLITICA_DE_PRIVACIDADE.md](docs/POLITICA_DE_PRIVACIDADE.md) | Política de privacidade (rascunho) |
| [docs/LICENCAS_DEPENDENCIAS.md](docs/LICENCAS_DEPENDENCIAS.md) | Licenças das dependências |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Como contribuir, commits e onde registrar mudanças |
| [docs/PONTUACAO_E_PENDENCIAS.md](docs/PONTUACAO_E_PENDENCIAS.md) | Nota por área e o que falta fazer |
| [docs/ARCHITECTURAL_REVIEW.md](docs/ARCHITECTURAL_REVIEW.md) | Revisão arquitetural completa (2026-12-04) |
| [docs/stitch_folio_mobile_design_system/folio_design_system.md](docs/stitch_folio_mobile_design_system/folio_design_system.md) | Sistema de design |
| [CHANGELOG.md](CHANGELOG.md) | Histórico de mudanças |

## Contribuindo

- Rode `flutter analyze` antes de commitar.
- Mensagens de commit no formato `tipo(escopo): descrição`, por exemplo `feat(viewer): ...`, `fix(trash): ...`, `docs: ...`.
- Decisões que mudam a arquitetura entram como um novo ADR em `docs/adr/`.
- Mudanças visíveis ao usuário entram no [CHANGELOG.md](CHANGELOG.md).

## Estado atual

Versão `1.0.0+1`, ainda sem publicação. Os testes, o PIN do Cofre e a assinatura de release já foram tratados; os pontos em aberto (criptografia do Cofre, CI no GitHub, LICENSE, entre outros) estão em [docs/PONTUACAO_E_PENDENCIAS.md](docs/PONTUACAO_E_PENDENCIAS.md).

## Licença

Ainda não definida. Sem uma licença, o código fica com todos os direitos reservados ao autor.
