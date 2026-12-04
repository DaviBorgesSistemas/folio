# Decisões de arquitetura (ADR)

Cada ADR registra uma decisão que já está no código, o motivo e o que ela custa. Os de 0001 a 0005 foram escritos depois de a decisão ser implementada, a partir do código e da análise de 2026-12-04. Onde o motivo original não está registrado, o texto diz isso.

| Nº | Decisão | Status |
|---|---|---|
| [0001](0001-estrutura-por-feature-e-get-it.md) | Estrutura por feature, `get_it` e `ValueNotifier` | Aceita, com violações de camada a corrigir |
| [0002](0002-varredura-por-sistema-de-arquivos.md) | Varredura por sistema de arquivos com `MANAGE_EXTERNAL_STORAGE` | Aceita, a reavaliar |
| [0003](0003-lixeira-propria.md) | Lixeira própria em pasta oculta | Aceita |
| [0004](0004-cofre-no-armazenamento-privado.md) | Cofre no armazenamento privado, com PIN e biometria | Aceita, com lacunas de segurança |
| [0005](0005-tema-por-paleta-estatica.md) | Tema por paleta estática (`AppColors`) | Aceita, a substituir |

## Como adicionar um ADR

1. Copie o último arquivo e use o próximo número (`0006-titulo-curto.md`).
2. Preencha **Contexto**, **Decisão** e **Consequências**.
3. Adicione a linha na tabela acima.
4. Para mudar uma decisão antiga, crie um ADR novo e marque o antigo como "Substituída por 000X". Não apague o antigo.
