# Licenças das dependências

Verificação feita em 2026-12-04 lendo o arquivo `LICENSE` de cada pacote instalado (`.dart_tool/package_config.json`). A classificação é por reconhecimento do texto da licença, não por ferramenta jurídica. Antes de publicar, confirme os casos que importam.

## Resultado

118 pacotes no total (diretos e transitivos), sem contar o próprio `folio`. **A contagem é de antes da remoção de `pro_image_editor`, `photo_manager_image_provider`, `cupertino_icons` e do `photo_manager` (SEC-009)**. O `image` voltou como dependência direta, fixo em 4.8.0 (DEBT-007), e o `integration_test` entrou nas dependências de desenvolvimento. Hoje o `pubspec.lock` tem menos pacotes e a tabela abaixo não foi refeita. Rode a verificação de novo antes de publicar:

| Licença | Pacotes |
|---|---|
| BSD-3-Clause | 80 |
| MIT | 22 |
| Apache-2.0 | 13 |
| Sem arquivo de licença no pacote | 2 (`flutter_test`, `flutter_web_plugins`, ambos do SDK do Flutter) |

Nenhum pacote com GPL, LGPL, AGPL ou MPL. Todas as licenças encontradas são permissivas e permitem uso em app fechado, desde que se mantenha o aviso de copyright e a licença.

## Dependências diretas

| Pacote | Versão | Licença |
|---|---|---|
| `crypto` | 3.0.8 | BSD-3-Clause |
| `flutter` | SDK | BSD-3-Clause |
| `flutter_svg` | 2.3.0 | MIT |
| `get_it` | 8.3.0 | MIT |
| `local_auth` | 3.0.1 | BSD-3-Clause |
| `open_filex` | 5.0.0 | BSD-3-Clause |
| `path_provider` | 2.1.5 | BSD-3-Clause |
| `pdf` | 3.12.0 | Apache-2.0 |
| `permission_handler` | 12.0.3 | MIT |
| `printing` | 5.14.3 | Apache-2.0 |
| `share_plus` | 12.0.2 | BSD-3-Clause |
| `shared_preferences` | 2.5.5 | BSD-3-Clause |
| `video_player` | 2.10.1 | BSD-3-Clause |
| `video_thumbnail` | 0.5.6 | MIT |

## O que esta verificação não cobre

- **Fonte Plus Jakarta Sans** (`assets/fonts/`): a licença conhecida da família é a SIL Open Font License 1.1, mas o arquivo de licença **não está no repositório**. Vale incluí-lo ao lado das fontes.
- **Ícones e imagens** em `assets/icons/` e `assets/images/`: não verifiquei a origem.
- **Vulnerabilidades** (CVE): este documento trata só de licença. Ver SEC-008 em `ACTION_PLAN.md`.
- **Avisos no app:** para publicar, o Flutter oferece a tela de licenças (`showLicensePage`) que lista os avisos dos pacotes. O app ainda não a expõe.

## Como repetir

Quando as dependências mudarem, rode `flutter pub get` e repita a leitura dos `LICENSE` dos pacotes listados em `.dart_tool/package_config.json`, ou use uma ferramenta própria para isso e atualize esta página.
