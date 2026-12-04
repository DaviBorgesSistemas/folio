# ADR 0003 — Lixeira própria em pasta oculta

**Status:** Aceita. Há melhorias previstas (DEBT-002, DEBT-008, SEC-004).

## Contexto

O Android não oferece uma lixeira que um app possa usar de forma uniforme para qualquer arquivo. O app apaga arquivos do usuário e precisa permitir desfazer.

## Decisão

- Itens apagados são movidos para `/storage/emulated/0/.FolioTrash`, com um índice que guarda o caminho de origem para a restauração.
- A opção **Mover para a Lixeira** em Definições (`moveToTrash`) liga e desliga esse comportamento.
- A mesma implementação (`TrashRepositoryImpl`) é reaproveitada pelo Cofre, com outra pasta (ver ADR 0004).
- Antes de apagar, a Lixeira confere os arquivos.

## Consequências

- Restauração simples e sem depender de API do sistema.
- O índice é um ponto único de falha: um erro de leitura pode zerá-lo e deixar arquivos órfãos na pasta (DEBT-002, crítico). A correção prevista é escrita atômica, não zerar em erro e reconstruir o índice a partir dos arquivos.
- Não há política de retenção: itens ficam até o usuário esvaziar (DEBT-008).
- A pasta fica no armazenamento compartilhado, por isso depende de `MANAGE_EXTERNAL_STORAGE` (ADR 0002).
- O Cofre depende da classe concreta da Lixeira (ARQ-004).
