# ADR 0004 — Cofre no armazenamento privado, com PIN e biometria

**Status:** Aceita, com lacunas de segurança conhecidas (SEC-002, SEC-005, SEC-006). SEC-001 foi tratado em parte (ver abaixo).

## Contexto

O usuário quer esconder fotos. A primeira versão usava uma pasta oculta no armazenamento compartilhado (`/storage/emulated/0/.FolioVault`), que qualquer gerenciador de arquivos enxerga.

## Decisão

- Os arquivos do Cofre ficam no armazenamento privado do app (`getApplicationSupportDirectory()/vault`), que outros apps não enxergam.
- Desinstalar o app apaga o Cofre.
- O acesso exige PIN de 4 dígitos e biometria opcional (`local_auth`). O PIN é guardado em `shared_preferences` como PBKDF2-HMAC-SHA256 (100 mil voltas) com sal aleatório. PINs do formato antigo (SHA-256 simples) são migrados no primeiro acerto.
- Erros seguidos geram espera crescente (a partir do 5º erro: 30 s, dobrando até 1 h), com o contador salvo em disco. A biometria é verificada pelo Android e não passa por essa espera.
- Há migração automática da pasta antiga para a nova.

## Consequências

- Isolamento melhor que a pasta oculta, e nenhum outro app lê os arquivos.
- Os arquivos **não são criptografados**. Quem tiver acesso ao aparelho com root, ou a um backup, lê as fotos (SEC-002).
- O PIN tem só 4 dígitos (10 mil combinações). A espera por tentativas protege contra tentativas na própria tela, mas quem copiar os dados do app (root ou backup) pode testar os 10 mil PINs offline, ainda que a derivação lenta encareça cada um. A defesa completa é criptografar o Cofre com chave no Keystore (SEC-002). A espera usa o relógio do aparelho, limitada a 1 h.
- Miniaturas do Cofre podem ficar no cache comum (SEC-005) e a tela não usa `FLAG_SECURE` nem re-bloqueia ao sair do app (SEC-006).
- A migração da pasta antiga move direto para a nova, sem passar pela galeria (DEBT-003 corrigido).
- Quem desinstala sem exportar perde as fotos do Cofre. O aviso na interface deve deixar isso claro (UX-005).
