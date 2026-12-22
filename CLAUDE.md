# Regras deste repositório

- **Usuário do GitHub:** sempre `vcj81` (conta, remoto e URLs).
- **Autor nos comentários de rastreio:** sempre `Junior`, em qualquer máquina: `[Alteração] Autor: Junior | Data/Hora: <dd/MM/yyyy HH:mm>`. Vale no lugar da resolução de autor da skill `dev-commit-push` (`gh api user` / `git config user.name`).
- **Depois de todo commit:** ao terminar, sempre devolver os comandos para conferir se a versão nova chegou nos projetos que usam o plugin `dev-utils`, com a versão do `plugins/dev-utils/.claude-plugin/plugin.json` do commit no lugar de `<versão>`. Lembrar que os projetos só enxergam a mudança depois do push para o GitHub (e só se o `version` tiver subido). Rodar na pasta do projeto que usa o plugin:

  macOS/Linux:
  ```bash
  # versão publicada no GitHub (esperado: <versão>)
  git -C ~/.claude/plugins/marketplaces/dev-jr fetch origin main --quiet && git -C ~/.claude/plugins/marketplaces/dev-jr show origin/main:plugins/dev-utils/.claude-plugin/plugin.json | grep '"version"'
  # versão instalada nesta máquina
  grep -A6 '"dev-utils@dev-jr"' ~/.claude/plugins/installed_plugins.json | grep '"version"'
  # se a instalada estiver atrás: atualizar
  claude plugin marketplace update dev-jr && claude plugin update dev-utils@dev-jr
  ```

  Windows (PowerShell):
  ```powershell
  # versão publicada no GitHub (esperado: <versão>)
  git -C "$env:USERPROFILE\.claude\plugins\marketplaces\dev-jr" fetch origin main --quiet; git -C "$env:USERPROFILE\.claude\plugins\marketplaces\dev-jr" show origin/main:plugins/dev-utils/.claude-plugin/plugin.json | Select-String '"version"'
  # versão instalada nesta máquina
  Select-String -Path "$env:USERPROFILE\.claude\plugins\installed_plugins.json" -Pattern '"dev-utils@dev-jr"' -Context 0,6
  # se a instalada estiver atrás: atualizar
  claude plugin marketplace update dev-jr; claude plugin update dev-utils@dev-jr
  ```

  Dentro de uma sessão do Claude Code aberta no projeto: `/plugin marketplace update dev-jr`, `/plugin update dev-utils@dev-jr` e `/reload-plugins` (a sessão aberta só passa a usar a versão nova depois do reload ou numa sessão nova); `/plugin` mostra a versão em uso.
