# Contribuindo com o Folio

## Preparar o ambiente

Veja os requisitos e como rodar no [README](README.md).

```bash
flutter pub get
flutter analyze
flutter test
```

## Antes de abrir uma mudança

1. `flutter analyze` sem erros e `flutter test` passando. O CI (`.github/workflows/ci.yml`) roda os dois a cada push e pull request.
2. `dart format .` aplicado.
3. Mudança em operação de arquivo, PIN ou controller precisa de teste (veja `test/`).
4. Testar no aparelho ou emulador os fluxos que a mudança toca. Mexer em mover, apagar, restaurar ou no Cofre exige cuidado extra: esses fluxos alteram arquivos reais do usuário.

## Commits

Formato `tipo(escopo): descrição`, em português, no presente:

| Tipo | Quando |
|---|---|
| `feat` | Funcionalidade nova |
| `fix` | Correção de bug |
| `docs` | Só documentação |
| `refactor` | Reorganização sem mudar comportamento |
| `test` | Testes |
| `chore` | Build, dependências, configuração |

Exemplo: `fix(trash): não zerar o índice quando a leitura falha`.

## Onde registrar o quê

- Mudança visível ao usuário: linha em [CHANGELOG.md](CHANGELOG.md), em "Não lançado".
- Decisão de arquitetura (nova ou que muda uma anterior): novo ADR em [docs/adr/](docs/adr/README.md).
- Dependência nova ou atualizada: conferir a licença e atualizar [docs/LICENCAS_DEPENDENCIAS.md](docs/LICENCAS_DEPENDENCIAS.md).
- Mudança no que o app acessa ou guarda: atualizar [docs/POLITICA_DE_PRIVACIDADE.md](docs/POLITICA_DE_PRIVACIDADE.md).

## Convenções de código

- Estrutura por feature (`data/`, `domain/`, `presentation/`). Ver [docs/ARQUITETURA.md](docs/ARQUITETURA.md).
- Cores vêm de `AppColors`, não de cores literais. Ao criar um widget que desenha com `CustomPaint`, passe o modo de tema ao painter para ele repintar na troca (ver [ADR 0005](docs/adr/0005-tema-por-paleta-estatica.md)).
- Interfaces em `domain/` levam comentário `///` dizendo o contrato: o que devolvem e quando falham.

## Testes de integração

`flutter test integration_test` desinstala o app ao final e apaga os dados privados dele (PIN, preferências, Cofre). Rode em emulador ou aparelho de teste, nunca com fotos no Cofre.
