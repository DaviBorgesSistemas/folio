# Política de privacidade — Folio

> **Rascunho.** Foi escrito a partir do que o código faz hoje. Revise e preencha o contato antes de publicar. Se o app mudar (rede, analytics, backup em nuvem), este texto precisa mudar junto.

Última atualização: 2026-12-04

## Resumo

O Folio funciona só no seu aparelho. Ele não envia suas fotos, vídeos ou dados para nenhum servidor, não tem conta, não tem anúncios e não usa ferramentas de rastreamento.

## O que o app acessa

- **Fotos e vídeos do aparelho.** Para listar, abrir, editar, mover, copiar, renomear e apagar. O app pede a permissão de acesso a todos os arquivos porque lê pastas diretamente e move arquivos entre elas.
- **Biometria.** Só para destravar o Cofre, usando o recurso do próprio Android. O app não recebe nem guarda sua digital ou rosto.

## O que o app guarda

Tudo fica no aparelho:

| Dado | Onde |
|---|---|
| Favoritos, álbuns criados e preferências | Armazenamento interno do app |
| PIN do Cofre | Só o hash com sal, no armazenamento interno do app. O PIN em si não é guardado |
| Arquivos do Cofre | Pasta privada do app. Desinstalar o app apaga o Cofre |
| Lixeira | Pasta oculta `.FolioTrash` no armazenamento do aparelho |
| Miniaturas | Cache temporário no aparelho |

## O que o app não faz

- Guarda um registro local de erros (`folio.log`, no armazenamento privado do app, até 256 KB). Ele não contém nomes de arquivo nem fotos e nunca sai do aparelho.
- Não usa a internet. O app de produção não declara a permissão de internet.
- Não coleta dados de uso, não registra falhas em servidor e não tem anúncios.
- Não compartilha dados com terceiros.

## Quando algo sai do app

Só por ação sua. Ao usar **Compartilhar**, **Imprimir** ou **Abrir com**, o arquivo é entregue ao app ou serviço que você escolher, e a política desse app passa a valer.

## Seus controles

- Você pode apagar arquivos, esvaziar a Lixeira e remover itens do Cofre a qualquer momento.
- Desinstalar o app remove os dados internos dele (favoritos, PIN, Cofre). A pasta da Lixeira fica no armazenamento do aparelho e pode precisar ser apagada manualmente.

## Contato

[preencher: e-mail do responsável]
