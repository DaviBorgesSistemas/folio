# Plano de Ação — folio

| Campo | Valor |
|-------|-------|
| Projeto | folio |
| Data da análise | 2026-12-04 |
| Versão do documento | 1.2 (reorganizado por quem destrava cada item) |

Esforço: P (≤2 dias), M (≤2 semanas), G (>2 semanas). Severidade e impacto de cada ID estão em `TECH_DEBT_REGISTER.md`. Itens concluídos saem desta lista (histórico em `CHANGELOG.md`). Notas em `PONTUACAO_E_PENDENCIAS.md`.

**Situação:** 22 de 37 débitos feitos, 5 parciais, 10 pendentes. Os 4 críticos (OPS-001, DEBT-002, SEC-001, SEC-003) estão feitos.

## 1. Falta só você (decisão ou ação sua)

| ID | Tarefa | Já feito | O que falta | Esforço |
|----|--------|----------|-------------|---------|
| DOC-003 | LICENSE | CHANGELOG e convenção de commits | Escolher a licença (MIT, Apache-2.0 ou proprietária) | P |
| SEC-009 | Política de privacidade | Permissões `READ_MEDIA_*` e `photo_manager` removidos; rascunho da política | Preencher o contato e revisar antes de publicar | P |
| OPS-002 | Assinar o APK no CI | O CI já roda no GitHub (analyze, testes e build release passam) | Criar os secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`; sem eles o APK do CI sai assinado com a chave de debug (e o artefato avisa) | P |

## 2. Falta conferir no aparelho

Já implementados e testados no computador, mas nunca vistos rodando. **Atenção:** o teste de integração desinstala o app e apaga o Cofre; use emulador ou aparelho de teste (veja o README).

| ID | O que conferir |
|----|----------------|
| DEBT-002 | Lixeira e Cofre com índice corrompido não perdem fotos |
| SEC-001 | Criar PIN (4, 6 e 8 dígitos), errar 5 vezes e ver a espera, reiniciar o app |
| SEC-005 / SEC-006 | Cofre sem miniaturas no disco; tela do Cofre não aparece em capturas nem nos recentes; fecha após 10 s fora do app |
| ARQ-006 | Mover/renomear/excluir foto e abrir a galeria do sistema: sem duplicata nem miniatura quebrada |
| UX-001 | Navegar com o TalkBack ligado |
| SEC-003 | Antes de publicar: gerar keystore com senha forte (`docs/ASSINATURA_RELEASE.md`) |

## 3. Falta eu fazer (parciais)

| ID | Tarefa | Já feito | O que falta | Esforço |
|----|--------|----------|-------------|---------|
| ARQ-002 | Injetar dependências nas telas | `VaultPinScreen`, `VaultScreen` e `TrashScreen` aceitam o repositório por construtor (padrão: `getIt`); 5 testes de widget do PIN | As demais telas (pastas, imagens, visualizador, splash, configurações) ainda usam `getIt` direto | M |
| ARQ-001 | Remover violações de camada | `domain`, `data` e `shared` não importam mais `presentation` (`SortOption` em `domain`, `isVideoPath` em `core/utils/media_type.dart`) | As telas ainda importam `data` direto: criar use cases (junto com o ARQ-002) | M |
| DEBT-006 | Favoritos por id estável | Marcar/desmarcar sem `exists` por toque | Id estável: o favorito se perde se outro app mover o arquivo. Exige consulta nativa ao MediaStore e aparelho | M |

## 4. Médio prazo (1–3 meses), pendentes

| ID | Tarefa | Responsável | Esforço | Impacto | Observação |
|----|--------|-------------|---------|---------|------------|
| SEC-002 | Criptografar arquivos e índice do Cofre com chave no Keystore | Segurança + Android | G | Alto | Maior ganho de segurança que resta. Muda o formato guardado: só com aparelho e backup |
| SEC-004 | Reavaliar a permissão ampla e mover a Lixeira para armazenamento privado | Android | M | Médio | Decisão de produto (loja) |
| ARQ-003 | Tema por `ThemeExtension`/`Theme.of`, sem rebuild forçado | Flutter | M | Médio | Resolve também o UX-004 |

## 5. Longo prazo (3–12 meses), pendentes

| ID | Tarefa | Responsável | Esforço | Impacto |
|----|--------|-------------|---------|---------|
| ARQ-005 | ADR e leitura via MediaStore com índice persistido/incremental | Android + Flutter | G | Alto |
| PERF-001 | Eliminar a varredura completa a cada abertura (depende do ARQ-005) | Flutter | G | Médio |
| DEBT-001 | Quebrar telas grandes (mais de 500 linhas) em widgets/controllers testáveis | Flutter | G | Médio |
| ARQ-004 | Abstrair caminhos de armazenamento e desacoplar Cofre da Lixeira | Flutter | P | Baixo |
| UX-002 | Internacionalização (`flutter_localizations`/ARB) | Flutter | M | Médio |
| UX-003 | Avaliar suporte a landscape/tablet | Flutter/Design | P | Baixo |
| UX-004 | Consolidar tokens de cor e eliminar cores literais | Flutter/Design | M | Baixo |
