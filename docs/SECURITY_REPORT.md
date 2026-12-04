# Relatório de Segurança — folio

> **Instantâneo de 2026-12-04.** Este relatório descreve o projeto na data da análise e não é atualizado. O status atual de cada item está em [TECH_DEBT_REGISTER.md](TECH_DEBT_REGISTER.md).

| Campo | Valor |
|-------|-------|
| Projeto | folio (app Flutter, Android) |
| Data da análise | 2026-12-04 |
| Versão do documento | 1.0 |
| Escopo | Revisão estática manual de configuração, Cofre, Lixeira, scanner, cache, manifest e dependências. Sem teste dinâmico, sem pentest em dispositivo, sem scanner de CVE. |

Os IDs são os mesmos de `ARCHITECTURAL_REVIEW.md` (fonte primária). Nenhum valor de segredo foi copiado; a busca por segredos teve **0 ocorrências** em `lib/`, `android/app/`, `*.kts`, `pubspec.yaml` e `*.md`.

## 1. Vulnerabilidades e fraquezas

| ID | Severidade | Título | Localização |
|----|-----------|--------|-------------|
| SEC-001 | **Crítica** | PIN de 4 dígitos, hash SHA-256 de 1 iteração, sem lockout | `vault_pin_screen.dart:9`; `vault_repository_impl.dart:50-83` |
| SEC-003 | **Crítica** | Release assinado com chave debug | `android/app/build.gradle.kts:35-37` |
| SEC-002 | Alta | Cofre sem criptografia; backup automático não desabilitado; biometria sem chave | `vault_repository_impl.dart:19-29`; `AndroidManifest.xml` (sem `allowBackup`); `vault_pin_screen.dart:49-58` |
| SEC-004 | Média | `MANAGE_EXTERNAL_STORAGE` e Lixeira em armazenamento compartilhado | `AndroidManifest.xml:8`; `permission_repository_impl.dart:6`; `trash_repository_impl.dart:12` |
| SEC-005 | Média | Miniaturas do Cofre no cache em claro | `vault_screen.dart:214`; `media_image.dart:25,62-95` |
| SEC-006 | Média | Sem `FLAG_SECURE`; Cofre não re-bloqueia | `MainActivity.kt`; `vault_screen.dart` (sem observer de ciclo de vida) |
| SEC-008 | Média | Supply chain sem scanner de CVE; muitos pacotes defasados | `pubspec.yaml`; `pub-outdated.json` |
| SEC-007 | Baixa | Validação de nome: aceita `.`/`..`, rejeição silenciosa | `folder_action_dialogs.dart:279-283`; `image_file_operations.dart:42-47` |
| SEC-009 | Baixa | Permissões declaradas sem uso; sem política de privacidade | `AndroidManifest.xml:2-4,7` |

### SEC-001 — PIN fraco (Crítica)
- **Descrição:** o PIN tem 10⁴ combinações. O hash é `sha256("$salt:$pin")` com uma única iteração, e `hash`+`salt` ficam em `SharedPreferences`. `verifyPin` e a tela de PIN não têm contador de tentativas, atraso progressivo nem bloqueio.
- **Impacto:** quem obtiver o arquivo de prefs (root, backup extraído, dispositivo comprometido) recupera o PIN em milissegundos. Na UI, é possível tentar PINs indefinidamente.
- **Recomendação:** KDF lento (PBKDF2/Argon2 com custo calibrado) ou, melhor, não armazenar verificador: derivar uma chave do PIN e validar por descriptografia; limitar tentativas com backoff persistente; permitir PIN maior/alfanumérico; guardar segredo no Android Keystore (`flutter_secure_storage` ou equivalente).

### SEC-002 — Cofre sem criptografia (Alta)
- **Descrição:** "bloquear" apenas move o arquivo para `<appSupport>/vault` (`TrashRepositoryImpl` reutilizada). O índice `.index.json` guarda os caminhos originais em claro. A biometria (`local_auth`, `biometricOnly: true`) é só um portão de UI, sem chave vinculada ao Keystore. O manifest não define `allowBackup`/regras de backup.
- **Impacto:** a confidencialidade depende exclusivamente do sandbox do Android. Em dispositivo com root, backup extraído (*comportamento depende da versão/targetSdk; requer verificação*) ou depuração ativa, as fotos ficam legíveis, apesar de o produto prometer um "Cofre".
- **Recomendação:** criptografar cada arquivo (AES-GCM com chave no Keystore protegida por biometria/PIN), cifrar o índice, definir `android:allowBackup="false"` ou `dataExtractionRules`/`fullBackupContent` excluindo `vault/` e as prefs do PIN.

### SEC-003 — Assinatura com chave debug (Crítica)
- **Descrição:** `signingConfig = signingConfigs.getByName("debug")` no build `release`, com o `TODO` do template ainda presente.
- **Impacto:** impossibilita publicar na Play Store com identidade própria; qualquer um pode assinar um APK com a mesma chave debug e instalá-lo como "atualização"; sem proteção de integridade do canal de distribuição. Suposição conservadora: o app pode ser distribuído.
- **Recomendação:** keystore de release fora do repositório, `key.properties` ignorado no git, assinatura via CI com segredos do provedor, Play App Signing.

### SEC-004 — Acesso total ao armazenamento e Lixeira compartilhada (Média)
- **Descrição:** a única permissão solicitada em código é `manageExternalStorage`. A Lixeira fica em `/storage/emulated/0/.FolioTrash` (oculta por ponto e `.nomedia`, mas não privada).
- **Impacto:** fotos "excluídas" continuam acessíveis a qualquer app com acesso total e por USB; permissão de alto risco e sujeita à política de "All files access" da Google Play (*requer verificação com a declaração de uso*).
- **Recomendação:** migrar para MediaStore/`READ_MEDIA_*` + SAF onde possível (ARQ-005); mover a Lixeira para armazenamento privado do app; se mantiver a permissão, documentar a justificativa.

### SEC-005 — Vazamento por cache de miniaturas (Média)
- **Descrição:** `vault_screen.dart:214` usa `mediaImage(...)`, que grava um PNG por foto em `systemTemp/folio_thumbs/<hash>.png`. A chave inclui o caminho do cofre; nada limpa esses arquivos ao desbloquear, apagar do cofre ou "bloquear" uma foto que já tinha miniatura na galeria.
- **Impacto:** versões reduzidas de imagens protegidas permanecem em claro fora do Cofre.
- **Recomendação:** não usar cache em disco para o Cofre (ou cache cifrado), purgar miniaturas ao bloquear/restaurar/excluir, e dar limite/evicção ao cache (DEBT-007).

### SEC-006 — Sem proteção de tela e de sessão (Média)
- **Descrição:** `MainActivity.kt` não ativa `FLAG_SECURE`; `VaultScreen` não observa `AppLifecycleState`, então permanece aberta quando o app volta do segundo plano.
- **Impacto:** miniatura nos "Recentes", captura de tela e acesso por quem pegar o aparelho desbloqueado com o app já aberto no Cofre (*aparência em recentes requer verificação em dispositivo*).
- **Recomendação:** `FLAG_SECURE` nas telas do Cofre (canal de método) e re-bloqueio ao `paused`/após timeout.

### SEC-007 — Validação de nomes (Baixa)
- **Descrição:** o diálogo rejeita `/` e `\`, mas aceita `.` e `..` (o diálogo de álbum usa `ext = ''`) e simplesmente não responde ao usuário. `renameImage` monta `'${_dirOf(path)}/$newName'` sem validar.
- **Impacto:** comportamento imprevisível/confuso; defesa em profundidade ausente na camada de dados. Sem vetor remoto (app sem entrada externa de nomes).
- **Recomendação:** validar na camada de dados (rejeitar separadores, `.`, `..`, nomes vazios/longos/caracteres inválidos) e exibir mensagem de erro.

### SEC-008 — Supply chain (Média)
Ver §3.

### SEC-009 — Minimização de permissões (Baixa)
- **Descrição:** `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_VISUAL_USER_SELECTED` e `ACCESS_MEDIA_LOCATION` estão declaradas, mas o código só solicita `manageExternalStorage` e não há uso de EXIF/GPS em `lib/`. Também não há política de privacidade no repositório.
- **Impacto:** superfície de permissão maior que a necessária; revisão da Play Store pode exigir justificativas.
- **Recomendação:** remover as não usadas (ou usá-las no lugar de MANAGE_EXTERNAL_STORAGE) e publicar política de privacidade.

## 2. Checklist LGPD / GDPR

Contexto: app 100% local, sem backend. O manifest principal não declara `INTERNET` (só debug/profile) e o `pubspec.yaml` não inclui SDK de rede/analytics/ads.

- [x] Sem coleta ou transmissão de dados pessoais identificada (nenhuma dependência de rede; 0 segredos)
- [x] Dados do usuário permanecem no dispositivo (fotos, vídeos, favoritos, PIN)
- [x] Transparência parcial: a UI informa que desinstalar apaga o Cofre (`vault_pin_screen.dart:178`)
- [ ] Política de privacidade publicada e linkada no app/loja (não encontrada)
- [ ] Minimização de permissões (SEC-009; SEC-004)
- [ ] Proteção adequada de dados sensíveis em repouso (fotos privadas): SEC-001/002/005
- [ ] Retenção definida para itens "excluídos" (DEBT-008: Lixeira sem prazo)
- [ ] Direito ao apagamento verificável: exclusão permanente apaga o arquivo da Lixeira (`deleteForever`), mas miniaturas em cache permanecem (SEC-005)
- [ ] Consentimento: não aplicável sem coleta; revisar caso telemetria seja adicionada (OPS-003)
- [ ] Segurança do tratamento (art. 46 LGPD): lacunas acima

Observação: este checklist não é parecer jurídico.

## 3. Status do supply chain

Fonte: `docs/_evidence/2026-12-04_155409/pub-outdated.json` (`flutter pub outdated`, exit code 0).

- **Advisories/descontinuados:** nenhum pacote com `isCurrentAffectedByAdvisory: true`, `isDiscontinued: true` ou `isCurrentRetracted: true`. *Isso não substitui um scanner de CVE.*
- **CVEs:** nenhum confirmado. Pendente de verificação com scanner de dependências (OSV-Scanner/Dependabot sobre `pubspec.lock`).
- **Diretas defasadas (current → latest):** `pro_image_editor` 12.0.0 → 14.32.0 (sem uso, DEBT-005), `share_plus` 12.0.2 → 13.3.1, `permission_handler` 12.0.3 → 13.0.2, `get_it` 8.3.0 → 9.3.0, `video_player` 2.10.1 → 2.14.1, `flutter_svg` 2.3.0 → 2.5.1, `image` 4.8.0 → 4.13.1 (fixado exato), `printing` 5.14.3 → 5.15.1, `pdf` 3.12.0 → 3.13.1, `cupertino_icons` 1.0.9 → 2.0.0, `local_auth` 3.0.1 → 3.0.2, `path_provider` 2.1.5 → 2.1.6, `shared_preferences` 2.5.5 → 2.5.6; dev: `flutter_lints` 5.0.0 → 6.0.0, `flutter_native_splash` 2.4.7 → 2.4.8.
- **Transitivas:** dezenas com versão mais nova (ex.: `archive` 4.0.9 → 4.7.1, `win32` 5.15.0 → 6.4.0, `xml` 6.6.1 → 7.2.0); sem avaliação de risco individual.
- **Licenças:** **não verificadas** (nem `pubspec.lock` nem `pub outdated` trazem licença). Pendente: scanner de licenças (ex.: `flutter pub deps` + `license_checker`/FOSSA) — DOC-004. Nenhuma licença copyleft foi afirmada.
- **Política de atualização:** ausente (sem Dependabot/Renovate; sem CI) — SEC-008/OPS-002.

## 4. Fora do escopo desta revisão
Teste dinâmico/rooted, análise do APK compilado, revisão do `printing/pdf` e do `open_filex` em profundidade, `trash_screen`, `settings_screen`, `all_files_screen`, `import_images_screen`.
