# Resumo Executivo — folio

> **Instantâneo de 2026-12-04.** Este relatório descreve o projeto na data da análise e não é atualizado. O status atual de cada item está em [TECH_DEBT_REGISTER.md](TECH_DEBT_REGISTER.md).

| Campo | Valor |
|-------|-------|
| Projeto | folio (aplicativo de galeria de fotos e vídeos para Android) |
| Data da análise | 2026-12-04 |
| Versão do documento | 1.0 |

## Nota geral: 4,7 de 10

O aplicativo já faz bastante coisa e foi construído com cuidado em vários pontos, mas ainda não está pronto para ser entregue a muitos usuários. Ele mexe diretamente nas fotos das pessoas (move, apaga, restaura e "esconde"), e hoje não tem testes automáticos nem proteção suficiente no recurso de fotos privadas. A nota indica risco **moderado a alto** para a reputação do produto se ele for lançado como está.

## Principais riscos

1. **Fotos privadas menos protegidas do que o aplicativo promete.** O "Cofre" usa um código de 4 números que pode ser descoberto por tentativa e erro, e as fotos guardadas nele não são embaralhadas (criptografadas). Quem tiver acesso ao aparelho ou a uma cópia dos dados pode vê-las.
2. **Risco de perda de fotos.** A lista de itens da Lixeira e do Cofre pode ser apagada por um erro de leitura. As fotos continuam no aparelho, mas o aplicativo deixa de encontrá-las.
3. **Mudanças sem rede de segurança.** Não há testes automáticos nem verificação automática a cada alteração. Qualquer ajuste pode quebrar funções importantes sem que ninguém perceba antes do usuário.
4. **Impedimento para publicar.** A versão final do aplicativo ainda é "assinada" com a chave de desenvolvimento. Isso impede uma publicação profissional e segura na loja de aplicativos.
5. **Risco de recusa ou questionamento na loja.** O aplicativo pede acesso a todos os arquivos do celular, uma permissão que a Google restringe, e não há política de privacidade publicada.

## Pontos fortes

- **Privacidade por padrão:** o aplicativo não envia nada pela internet e não usa ferramentas de rastreamento. Os dados ficam no aparelho.
- **Organização clara do código:** facilita evoluir o produto e treinar novas pessoas.
- **Cuidado com as fotos do usuário:** a Lixeira confere os arquivos antes de apagar e permite desfazer ações; o editor nunca altera a foto original.
- **Experiência visual consistente:** existe um padrão de design documentado, com carregamento suave e fluxos bem pensados.
- **Boa base de desempenho:** miniaturas são guardadas para abrir rápido e a leitura da biblioteca não trava a tela.

## Recomendação

**Investir agora (próximas semanas):**
- Criar testes automáticos e uma verificação automática a cada alteração, começando pelas funções que movem ou apagam fotos.
- Proteger melhor o Cofre: bloquear tentativas repetidas e fortalecer a proteção do código.
- Corrigir o ponto em que a lista da Lixeira/Cofre pode ser perdida.
- Configurar a assinatura profissional da versão final.

**Pode esperar (próximos meses):**
- Embaralhar (criptografar) as fotos do Cofre. É a correção mais completa, mas também a mais trabalhosa.
- Reorganizar partes do código, melhorar acessibilidade, idiomas e documentação.
- Repensar a forma de ler a biblioteca de fotos, para ganhar velocidade e reduzir permissões.

Limitações desta análise: foi revisão do código e da configuração. Não houve testes em aparelho real, medição de cobertura de testes nem verificação automática de vulnerabilidades e licenças das bibliotecas usadas; esses itens ficam como próximos passos.
