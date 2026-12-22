# dev-utils

Plugin do Claude Code com alertas e skills de fluxo de trabalho.

Funciona no **Windows** e no **macOS**: os hooks passam por `scripts/run-hook.sh`, que detecta o sistema e chama a versão certa (`.ps1` no Windows, `.sh` no macOS); as skills escolhem os comandos conforme o sistema da sessão.

## Hooks (alertas)

- **Notification** — som + notificação do sistema quando o Claude precisa da sua interação (pedido de permissão ou pergunta)
- **Stop** — som + notificação quando o Claude termina a tarefa e fica aguardando
- **SessionStart** — atualiza o plugin sozinho quando há versão nova na marketplace (ver [Atualizações](#atualizações)) e carrega os **Padrões de Projeto** (`instrucoes/padroes-projeto.md`) como instruções obrigatórias da sessão

## Padrões de Projeto (instruções automáticas)

Não é mais uma skill/comando: o conteúdo de `instrucoes/padroes-projeto.md` é injetado em toda sessão de todo projeto que usa o plugin e deve ser seguido sempre — toda interface web deve nascer preparada para instalação como PWA (manifest, service worker, HTTPS), e todo arquivo deve estar em UTF-8 com charset explícito nas páginas (acentuação igual em homologação e produção), com revisão de projetos existentes e sugestões contínuas de ajuste. Para mudar os padrões, edite esse arquivo.

## Skills

- **dev-commit-push** — commit + push com aprovação prévia obrigatória da mensagem e dos arquivos; antes de propor o commit, confere o comentário de cada linha/bloco alterado — `[Alteração]` com `Autor: <usuário do GitHub>` (resolvido via `gh api user`, com fallback `git config user.name`), Data/Hora e o que mudou, substituindo comentários de alterações anteriores daquele trecho; nada de cabeçalho ou texto explicativo no começo de páginas, classes e arquivos, nem em arquivo novo — e checa a acentuação/encoding dos arquivos do commit. Trabalha em três modos (commit direto na MAIN, acumular na branch DEV, promover DEV → MAIN); no commit direto na MAIN, confere **sempre** se a DEV tem commits ainda não promovidos (local e `origin/DEV`) e, se tiver, lista esses commits e pergunta se quer promover antes, commitar só na MAIN, salvar na DEV ou cancelar
- **dev-deploy** (antigo `dev-deploy-prod`) — deploy de classes/páginas num servidor IRIS/Caché via API Atelier. **Pergunta sempre o destino: servidor de testes ou de produção** (`--ambiente teste|producao`) e busca os dados de conexão salvos localmente — produção no `.env` do repositório; testes no `.env` (`TESTE_*`) ou, se não houver, no servidor cadastrado no VS Code (`intersystems.servers` / `objectscript.conn`). Aprovação prévia da lista de itens, backup XML automático só em produção (rollback) e retenção dos 3 mais recentes. **Verificação de acentuação** em todo deploy (`acentuacao.py`): bloqueia arquivo fora de UTF-8 ou com acento corrompido, compara com a versão atual do servidor de destino, testa a gravação no servidor com uma sonda temporária antes de enviar, confere cada item depois de gravado (divergência cancela a compilação) e confere as páginas CSP compiladas; `--verificar` roda só a parte que não grava nada. Config/segredos/backups ficam sempre no repositório alvo (`.claude/dev-deploy/`; a pasta antiga `.claude/dev-deploy-prod/` ainda é lida), nunca no plugin — espera repo com estrutura `src/cls`, `src/mac`, `src/inc`, `src/oth`

## Instalação em uma máquina nova

```
claude plugin marketplace add vcj81/dev-jr
claude plugin install dev-utils@dev-jr
```

Ou, dentro de uma sessão interativa do Claude Code:

```
/plugin marketplace add vcj81/dev-jr
/plugin install dev-utils@dev-jr
```

Depois, ligue o auto-update da marketplace (vem desligado em marketplaces de terceiros): `/plugin` → aba **Marketplaces** → `dev-jr` → **Enable auto-update**. Ou, direto no `~/.claude/settings.json`:

```json
"extraKnownMarketplaces": {
  "dev-jr": {
    "source": { "source": "github", "repo": "vcj81/dev-jr" },
    "autoUpdate": true
  }
}
```

Pronto — vale para todos os projetos da máquina.

## Atualizações

O plugin se mantém atualizado por dois caminhos, sem precisar rodar `/plugin marketplace update dev-jr` e `/plugin update dev-utils` à mão:

- **Hook SessionStart** (`scripts/check-plugin-update.ps1` no Windows, `.sh` no macOS) — no início de cada sessão, compara a versão carregada no projeto com a do `origin/main` da marketplace. Se houver versão nova, roda `claude plugin marketplace update dev-jr` e `claude plugin update dev-utils@dev-jr` a partir da pasta do projeto (assim atualiza também instalações antigas de escopo projeto) e avisa na tela. A sessão aberta continua na versão anterior: a nova entra com `/reload-plugins` ou na próxima sessão.
- **Auto-update nativo do Claude Code** (`"autoUpdate": true`, ver [Instalação](#instalação-em-uma-máquina-nova)) — reforço: alguns minutos depois da primeira mensagem da sessão, o próprio Claude Code atualiza a marketplace e o plugin.

**Ao publicar mudanças no plugin, sempre suba o `version` em `plugins/dev-utils/.claude-plugin/plugin.json`.** É essa string que o Claude Code compara para saber se há atualização: commit sem mudar a versão não chega em nenhum projeto.

Observação: `DISABLE_AUTOUPDATER=1`, `DISABLE_UPDATES=1` ou `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1` desligam o auto-update nativo (o hook continua funcionando); para religar, defina também `FORCE_AUTOUPDATE_PLUGINS=1`.

## Estrutura

```
.claude-plugin/marketplace.json      # registro do marketplace (dev-jr)
plugins/dev-utils/
  .claude-plugin/plugin.json         # manifesto do plugin
  hooks/hooks.json                   # hooks SessionStart, Notification e Stop
  instrucoes/padroes-projeto.md      # padrões de projeto (PWA obrigatório), injetados via SessionStart
  scripts/run-hook.sh                # detecta o SO e chama o .ps1 (Windows) ou o .sh (macOS) de mesmo nome
  scripts/notify.{ps1,sh}            # som + notificação do sistema
  scripts/check-plugin-update.{ps1,sh} # atualiza o plugin sozinho no início da sessão quando há versão nova
  scripts/load-padroes-projeto.{ps1,sh} # injeta instrucoes/padroes-projeto.md no contexto da sessão
  skills/dev-commit-push/SKILL.md    # commit com aprovação prévia + comentário só nas linhas/blocos alterados
  skills/dev-deploy/SKILL.md         # deploy IRIS/Caché em testes ou produção (API Atelier)
  skills/dev-deploy/deploy.py        # script do deploy (config/backups ficam no repo alvo)
  skills/dev-deploy/acentuacao.py    # verificação/correção de acentuação e encoding (usado no deploy e no commit)
  skills/dev-deploy/.env.example
```

## Requisitos

**Windows**

- Windows 10/11 (usa PowerShell e notificações toast)
- Git for Windows com Git Bash (os hooks começam por um script `sh`)
- Python acessível como `python` (deploy e checagem de acentuação)
- Verifique se o "Assistente de Foco" (Não Perturbe) do Windows não está silenciando as notificações

**macOS**

- Ferramentas de linha de comando da Apple, que trazem `git` e `python3`: `xcode-select --install`
- Autor dos commits configurado: `git config --global user.name "..."` e `git config --global user.email "..."`
- Se tocar o som mas não aparecer o banner: Ajustes do Sistema → Notificações → **Editor de Scripts** → permitir notificações (e conferir se o modo Foco não está ativo)

Ao mudar um hook, altere as duas versões (`.ps1` e `.sh`). Os `.sh` precisam ficar com quebra de linha LF — o `.gitattributes` garante isso.
