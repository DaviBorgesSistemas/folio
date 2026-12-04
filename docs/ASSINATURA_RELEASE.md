# Assinatura do release (SEC-003)

O Android só instala atualizações de um app se elas forem assinadas com a **mesma chave** da versão instalada. Um release assinado com a chave de debug não serve para publicar: qualquer pessoa tem essa chave.

## Como o projeto está configurado

[android/app/build.gradle.kts](../android/app/build.gradle.kts) lê a assinatura de `android/key.properties`:

| Situação | O que acontece |
|---|---|
| `android/key.properties` existe | O release é assinado com a sua chave |
| Não existe | Usa a chave de debug e imprime um **AVISO**. Serve só para testar (`rps run:release`) |
| Não existe e `FOLIO_REQUIRE_SIGNING=1` | O build **falha**. Use esta variável em qualquer build de publicação |

`*.jks` e `*.keystore` estão no `.gitignore` do Android e não vão para o git. O `key.properties` **não** está mais ignorado, por decisão do titular (uso pessoal): se o repositório for enviado ao GitHub, a senha vai junto. Antes de publicar o repositório ou o app, volte a ignorá-lo (`key.properties` no `android/.gitignore`) e troque a senha.

## Passo a passo

### 1. Gerar a keystore (uma vez só)

Guarde o arquivo **fora** da pasta do projeto, por exemplo em `C:\Users\SEU_USUARIO\chaves\`.

```powershell
keytool -genkeypair -v -keystore C:\Users\SEU_USUARIO\chaves\folio-release.jks `
  -alias folio -keyalg RSA -keysize 2048 -validity 10000
```

O `keytool` vem com o JDK (também dentro do Android Studio). Ele pergunta as senhas e seus dados.

### 2. Criar o `android/key.properties`

Copie [android/key.properties.example](../android/key.properties.example) para `android/key.properties` e preencha:

```properties
storePassword=...
keyPassword=...
keyAlias=folio
storeFile=C:/Users/SEU_USUARIO/chaves/folio-release.jks
```

Use barras `/` no caminho.

### 3. Gerar o release

```powershell
$env:FOLIO_REQUIRE_SIGNING = "1"
flutter build appbundle --release   # para a Play Store
flutter build apk --release         # para instalar direto
```

### 4. Conferir com qual chave foi assinado

```powershell
cd android
.\gradlew.bat :app:signingReport
```

Na variante `release` deve aparecer `Store:` com o caminho da **sua** keystore e `Alias: folio`, e não `debug.keystore`.

## Cuidados

- **Faça backup da keystore e das senhas** (por exemplo, em um gerenciador de senhas e uma cópia offline). Perder a keystore significa não poder mais atualizar o app com a mesma identidade.
- **Nunca** envie a keystore, o `key.properties` ou as senhas para o GitHub nem as cole em mensagens.
- Na Play Store, ative o **Play App Signing**: o Google guarda a chave de assinatura final e você usa uma chave de envio, que pode ser trocada se for perdida. Isso reduz o risco de perder a keystore.
- **No CI:** o job `build` de `.github/workflows/ci.yml` recria o `key.properties` a partir de secrets do GitHub. Para assinar de verdade, cadastre em *Settings > Secrets and variables > Actions*: `KEYSTORE_BASE64` (o `.jks` em base64, ex.: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("caminhoolio-release.jks"))`), `KEYSTORE_PASSWORD` e `KEY_ALIAS` (`folio`). Sem eles o APK sai com a chave de debug e o artefato se chama `folio-apk-assinado-com-debug`.

## Estado atual

Já existe uma keystore em `C:\Users\<usuário>\chaves\folio-release.jks` (alias `folio`, CN=Folio) e o `android/key.properties` aponta para ela. Um APK release foi gerado com `FOLIO_REQUIRE_SIGNING=1` e conferido com `apksigner`.

- **Senha fraca:** a senha atual é simples e serve só para uso pessoal. **Antes de publicar na Play Store**, gere outra keystore com senha forte (passo 1) e atualize o `key.properties`.
- **Caminho com acento:** se a pasta de usuário tiver acento (ex.: `Cezário`), escreva-o no `key.properties` como escape Unicode (`Cez\u00e1rio`). Sem isso o Gradle lê o caminho errado e diz que a keystore não existe.
- **Backup:** falta guardar uma cópia do `.jks` e da senha fora do computador.
