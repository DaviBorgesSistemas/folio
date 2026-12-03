---
name: avaliar-projeto
description: Avalia a estrutura e o contexto do projeto atual (stack, pastas, convenções, documentação, agentes/skills existentes) e grava um diagnóstico em .claude/projetos/{nome}/CLAUDE.md, sem assumir nada fixo. Use quando o usuário pedir "avaliar o projeto", "entender a estrutura", "diagnóstico do repo" ou equivalente.
allowed-tools: Read, Glob, Grep, Bash(git status:*), Bash(git log:*), Bash(ls:*), Write
---

# Avaliar Projeto

Avalie o repositório do diretório de trabalho atual e grave um diagnóstico factual. Descubra tudo pelo que existe no repo; não presuma stack nem convenções. Só leitura, exceto a gravação do relatório.

## Onde salvar

`.claude/projetos/{nome_projeto}/CLAUDE.md`, com `{nome_projeto}` = nome da pasta raiz do repo. Sobrescreve a cada execução (reflete o estado atual, não histórico). Crie a pasta se faltar.

## Passos

1. **Tipo de repo**: código de aplicação, repositório de conteúdo (guias/docs), monorepo ou misto? Isso decide o que as próximas etapas procuram.
2. **Stack**: manifestos (`package.json`, `pubspec.yaml`, `pyproject.toml`, `go.mod`, `Cargo.toml`, `*.csproj`, `composer.json`…) → linguagem, framework, gerenciador, versões, scripts de build/test/lint. Em repos mistos, uma entrada por subprojeto.
3. **Estrutura**: pastas de 1º e 2º nível (ignore `node_modules`, `.git`, `out/`, `build/`, `dist/`); por tipo ou por domínio. Aponte pastas grandes ou geradas que não deviam estar versionadas (`git check-ignore` / `.gitignore`).
4. **Convenções observadas**: nomes de arquivo, padrão de módulos/componentes, linter/formatter configurado. Infira de exemplos reais e cite um arquivo como evidência. **Não rode** instalação nem builds; rode lint/testes só se o comando já for evidente, rápido e sem efeito colateral.
5. **Documentação e configuração**: `CLAUDE.md` raiz (resuma o que define), `README.md`, `docs/`, `.claude/agents/`, `.claude/skills/`, `.claude/settings.json` (permissões que parecem obsoletas ou amplas demais). Liste agentes/skills com uma linha cada e aponte referências quebradas dentro deles (caminhos citados que não existem).
6. **Estado do git**: branch, mudanças não commitadas (contagem e áreas), últimos commits — só o suficiente para contextualizar.
7. **Lacunas e divergências**: o que o `CLAUDE.md`/README diz e o código contradiz; ausência de CLAUDE.md, de comando de teste, de lint. Só fatos objetivos — sem propor mudança de arquitetura.

## Relatório

Seções: **Tipo e resumo (2–3 linhas)**, Stack, Estrutura, Convenções observadas, Documentação e configuração, Estado do git, Lacunas/divergências. Cada afirmação não trivial com o caminho de evidência. Primeira linha: `Gerado por /avaliar-projeto em AAAA-MM-DD`.

Grave o arquivo, depois mostre na conversa um resumo curto (não o arquivo inteiro) e o caminho salvo.
