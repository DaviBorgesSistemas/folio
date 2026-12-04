# ADR 0002 — Varredura por sistema de arquivos com `MANAGE_EXTERNAL_STORAGE`

**Status:** Aceita, a reavaliar (ARQ-005, SEC-004, PERF-001).

## Contexto

O app precisa listar pastas e mídias, e também mover, copiar, renomear e apagar arquivos reais, inclusive em pastas como as do WhatsApp. O Android oferece o MediaStore (via `photo_manager`) e o acesso direto ao sistema de arquivos. O motivo original da escolha não está registrado.

## Decisão

- `lib/features/read_device/data/datasources/device_scanner.dart` percorre o armazenamento recursivamente.
- A permissão central é `MANAGE_EXTERNAL_STORAGE` ("acesso a todos os arquivos"), pedida pelo fluxo em `lib/features/permission/`.
- O MediaStore é avisado por um canal nativo próprio (`MediaSync`, `MediaScannerConnection`) a cada mover, copiar, renomear, excluir e bloquear. O `photo_manager` foi removido.
- O resultado da varredura fica em cache só em memória (`device_repository_impl.dart`).

## Consequências

- Controle total sobre os arquivos e o que o MediaStore não mostra, como pastas ocultas.
- A Google restringe `MANAGE_EXTERNAL_STORAGE` na Play Store e exige justificativa. A permissão pode levar a recusa na publicação (SEC-004).
- Cada abertura ou recarga varre tudo, com custo proporcional ao tamanho da biblioteca (PERF-001).
- O caminho `/storage/emulated/0` é fixo no código. Só funciona no volume primário do usuário 0 (ARQ-004).
- Só o Cofre avisa o MediaStore, então outras galerias podem listar itens que já mudaram (ARQ-006).

## Alternativa avaliada na análise

Ler pelo MediaStore, com índice persistido e atualização incremental. Reduz permissões e tempo de abertura, mas é um trabalho grande (ARQ-005, esforço G). Se for adotada, vira um novo ADR que substitui este.
