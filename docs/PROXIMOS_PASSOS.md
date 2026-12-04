# Próximos passos — folio

Registro para retomar o trabalho depois. Estado em **2026-12-04**, último commit enviado: `35a1157`. O estado detalhado de cada débito está em `TECH_DEBT_REGISTER.md`, `ACTION_PLAN.md` e `PONTUACAO_E_PENDENCIAS.md`.

**Onde estamos:** 22 de 37 débitos feitos, 5 parciais, 10 pendentes. Nota geral estimada: 6,5 de 10. `flutter analyze` limpo, 135 testes passando, CI e scanner de CVE verdes no GitHub.

## 1. Depende de você

| O quê | Como |
|-------|------|
| **LICENSE** (DOC-003) | Escolher a licença (MIT, Apache-2.0 ou proprietária) e criar o arquivo `LICENSE`; ajustar a seção "Licença" do README |
| **Contato na política de privacidade** (SEC-009) | Preencher o contato em `docs/POLITICA_DE_PRIVACIDADE.md` e revisar antes de publicar |
| **Secrets do CI** (OPS-002) | No GitHub: Settings → Secrets → `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`. Sem eles o APK do CI sai assinado com a chave de debug |
| **Keystore com senha forte** (SEC-003) | Antes de publicar na loja: gerar outra keystore, fazer backup e atualizar `docs/ASSINATURA_RELEASE.md` |
| **Conferir no aparelho** | Veja a seção 2 |

## 2. Conferir no aparelho (nunca vistos rodando)

Em **emulador ou aparelho de teste**. O teste de integração desinstala o app e apaga o Cofre.

- **DEBT-002:** Lixeira e Cofre com índice corrompido não perdem fotos.
- **SEC-001:** criar PIN de 4, 6 e 8 dígitos, errar 5 vezes e ver a espera, reiniciar o app e a espera continuar. A tela de criar PIN deve caber sem cortar o teclado.
- **SEC-005 e SEC-006:** o Cofre não deixa miniaturas no disco, a tela não aparece em captura nem nos recentes e fecha após 10 s fora do app.
- **ARQ-006:** mover, renomear ou excluir uma foto e abrir a galeria do sistema: sem duplicata nem miniatura quebrada.
- **UX-001:** navegar com o TalkBack ligado.
- **DEBT-007:** as miniaturas aparecem normais (agora em JPEG) e a pasta de cache não passa de 200 MB.
- **DEBT-008:** a Lixeira mostra "apagadas após 30 dias".
- **OPS-003:** Definições → "Enviar registro de erros" abre o compartilhamento (ou avisa que não há erros).

## 3. Parciais (falta eu fazer)

| ID | O que falta |
|----|-------------|
| **ARQ-002** | As telas de pastas, imagens, visualizador, splash e configurações ainda chamam `getIt` direto. Usar o mesmo padrão já aplicado em `VaultPinScreen`, `VaultScreen` e `TrashScreen`: parâmetro opcional no construtor, com `getIt` como padrão |
| **ARQ-001** | As telas ainda importam `data` direto (`image_file_operations`, `folder_images_loader`). Criar use cases/repositórios no `domain`. Fazer junto com o ARQ-002 |
| **DEBT-006** | Favoritos por id estável: hoje são por caminho e se perdem se outro app mover o arquivo. Exige consulta nativa ao MediaStore (canal Kotlin) e aparelho |

## 4. Pendentes

**Médio prazo**
- **SEC-002, criptografar o Cofre** (maior ganho de segurança que resta). Plano: chave AES-256 no Android Keystore, criptografia em blocos (vídeos grandes não cabem inteiros na memória), vídeo e miniatura decifrados só em memória ou em arquivo temporário apagado ao sair. Muda o formato guardado, por isso precisa de migração e de teste no aparelho. O Cofre do celular está vazio desde que o app foi desinstalado, então agora é o melhor momento.
- **SEC-004, permissão ampla e Lixeira pública:** decisão de produto. Tirar `MANAGE_EXTERNAL_STORAGE` muda como o app lê o aparelho e é o que mais pesa para a Play Store.
- **ARQ-003, tema:** migrar de `AppColors` estático e rebuild forçado para `ThemeExtension`/`Theme.of`. Resolve também o UX-004.

**Longo prazo**
- ARQ-005 (leitura via MediaStore com índice persistido, precisa de ADR antes), PERF-001 (depende do ARQ-005), DEBT-001 (quebrar as 5 telas com mais de 500 linhas), ARQ-004 (caminhos hardcoded), UX-002 (i18n), UX-003 (landscape/tablet), UX-004 (tokens de cor).

## 5. Armadilhas

- **Teste de integração apaga o Cofre.** `flutter test integration_test` desinstala o app no final. Já aconteceu uma vez neste celular. Use emulador. O aviso está no README e no topo de `integration_test/app_test.dart`.
- **`android/key.properties` está no repositório público.** Foi decisão sua e vale a pena lembrar: ele tem `storePassword` e `keyPassword` (fracas). O `.jks` fica fora do projeto, então só as senhas estão expostas. Troque a keystore antes de publicar.
- **Pacote `image` fixo em 4.8.0.** A 4.11 não compila com o `archive` 4.0.9 do lock. Se atualizar um, atualize o outro e rode `flutter test`.
- **PRs do Dependabot:** o de Kotlin 2.4.21 falhou no CI. Revisar cada um antes de aceitar.
- **Ao editar os documentos por script:** filtrar linhas por ID já apagou uma linha da tabela de notas. Conferir as tabelas depois.
- **Ao mexer em fluxos de arquivo:** `MediaSync.scan` precisa ser chamado depois de mover, copiar, renomear ou excluir (já está em `image_file_operations.dart` e em `TrashRepositoryImpl._move`).

## 6. Como retomar

```
flutter pub get
flutter analyze          # deve dar "No issues found"
flutter test             # 135 testes
flutter test integration_test -d <emulador>   # NUNCA no celular com fotos no Cofre
```

Ordem sugerida: (1) você faz a seção 1 e confere a seção 2; (2) ARQ-002 e ARQ-001 nas telas restantes; (3) SEC-002; (4) ARQ-003; (5) o longo prazo.

A cada item tratado, atualizar juntos `ACTION_PLAN.md`, `PONTUACAO_E_PENDENCIAS.md`, `TECH_DEBT_REGISTER.md` e `CHANGELOG.md`.
