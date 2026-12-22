---
name: dev-deploy
description: Deploy de classes (.cls) e páginas (.csp) num servidor IRIS/Caché via API Atelier — pergunta sempre se o destino é o servidor de TESTES ou de PRODUÇÃO e busca os dados de conexão salvos localmente (.env do repositório ou servidor cadastrado no VS Code), com aprovação prévia da lista de itens. Usar quando o usuário pedir para fazer deploy, publicar, subir ou enviar alterações para testes, homologação ou produção, ou invocar /dev-deploy (antigo /dev-deploy-prod). Espera um repo com estrutura `src/cls`, `src/mac`, `src/inc`, `src/oth` (padrão de export ObjectScript via VS Code).
---

# Deploy em Testes ou Produção (servidor IRIS/Caché)

Envia itens ao servidor de **testes** ou de **produção** do repositório atual via API Atelier e compila. Fluxo com aprovação obrigatória — NUNCA enviar nada antes do usuário escolher o destino e aprovar a lista.

Este skill roda de um plugin compartilhado entre repositórios — `deploy.py` fica instalado uma vez só, mas config/segredos/backups são sempre locais a cada repositório onde é usado (nunca dentro do plugin). Todo comando abaixo deve ser executado com o diretório de trabalho na **raiz do repositório alvo** (onde fica a pasta `src/`).

## Sistema operacional

`python` nos comandos abaixo vale para o Windows. No macOS/Linux use `python3` (lá `python` não existe) — conferir o sistema no ambiente da sessão ou com `uname -s`, sem perguntar ao usuário. Se o macOS responder que faltam as ferramentas de desenvolvedor, pedir ao usuário para rodar `xcode-select --install`.

## 0. Escolher o destino (sempre perguntar primeiro)

Antes de qualquer outro passo, perguntar com AskUserQuestion: `Enviar para qual servidor?`

- **Testes** — servidor de testes/homologação (`--ambiente teste`)
- **Produção** — servidor de produção (`--ambiente producao`)

Perguntar mesmo que o pedido já cite um ambiente (nesse caso, a opção citada vem primeiro). Sem resposta, não seguir. A escolha vale para todos os comandos desta rodada: **todo** comando `deploy.py` leva `--ambiente <teste|producao>` (o script recusa rodar sem ele).

Em seguida, mostrar de onde vêm os dados e testar a conexão (não envia nada):

```bash
python "<base directory>/deploy.py" --ambiente teste --destino
```

A saída mostra servidor, namespace, usuário e a origem dos dados (ex.: `Destino: servidor de TESTES — http://host:57772 ns IBTECH (usuário X; dados de VS Code, servidor 'nome' em .../settings.json)`). Se faltar dado, seguir "Configuração" abaixo.

## Configuração (dados de conexão salvos localmente)

O script procura sozinho os dados do ambiente escolhido — nunca pedir host/usuário/senha no chat se já estiverem salvos.

- **Produção**: `PROD_HOST`, `PROD_USER`, `PROD_PASSWORD`, `PROD_NAMESPACE` em `<raiz do repo>/.claude/dev-deploy/.env`.
- **Testes**: `TESTE_*` no mesmo `.env`, se existir `TESTE_HOST`; senão, o servidor cadastrado no **VS Code** (extensão InterSystems): `objectscript.conn` / `intersystems.servers` do `.vscode/settings.json` do repositório e, depois, do `settings.json` do usuário (Windows, macOS e Linux; também Insiders e Cursor). Qual servidor: `TESTE_SERVIDOR` do `.env` → o `server` do `objectscript.conn` → o único cadastrado → o único cujo nome/descrição indica teste/homologação (`hml`, `homolog`, `test`, `dev`). O `.env` completa o que o VS Code não tiver — ex.: `TESTE_PASSWORD` quando a senha fica no chaveiro do VS Code, fora do `settings.json`.
- **Compatibilidade**: se `.claude/dev-deploy/.env` não existir, o script lê o antigo `.claude/dev-deploy-prod/.env`. Ao mexer na configuração de um repo que ainda usa a pasta antiga, propor mover o `.env` para `.claude/dev-deploy/` (com aprovação).

Se o script disser que faltam dados:
1. Localizar `.env.example` ao lado do `deploy.py` deste skill (caminho mostrado em "Base directory for this skill" no cabeçalho da invocação)
2. Criar a pasta `<raiz do repo>/.claude/dev-deploy/` e copiar o `.env.example` pra lá como `.env` (se ainda não existir)
3. Pedir ao usuário só os dados que faltam (host:porta, usuário, senha, namespace, ou `TESTE_SERVIDOR` quando houver mais de um servidor no VS Code) — nunca aceitar a senha digitada direto no chat; pedir pra editar o arquivo fora da conversa (ex.: no editor) e confirmar quando salvar
4. Repetir o `--destino`

Adicionar ao `.gitignore` do repo alvo, se ainda não tiver:
```
.claude/dev-deploy/.env
.claude/dev-deploy/backups/
.claude/dev-deploy-prod/
```

## 1. Levantar itens

Determinar o que deployar, nesta ordem de preferência:

- Usuário informou commits/range (ex.: `HEAD~2..HEAD`): `git diff --name-only <range>` filtrando `src/`
- Usuário informou arquivos/itens explícitos: usar direto
- Sem argumento: propor o diff `origin/main..HEAD` + working tree; se vazio, propor o último commit (`HEAD~1..HEAD`)

Mapeamento arquivo → item (o script `deploy.py` faz isso sozinho quando recebe `--files`):
- `src/cls/IBTech/Ca/X.cls` → `IBTech.Ca.X.cls` (barras viram pontos)
- `src/oth/ibtech/icfpages/.../pagina.csp` → `/ibtech/icfpages/.../pagina.csp` (mantém barras, adiciona `/` inicial)
- Estáticos (js/css/imagens) e arquivos fora de `src/` não entram — avisar se aparecerem

## 1.1. Verificar acentuação (sempre, antes da aprovação)

Problema que evita: labels/textos acentuados certos num servidor e "desconfigurados" no outro. Rodar com os mesmos itens do passo 1 — **não grava nada** no servidor de destino (só leitura):

```bash
python "<base directory>/deploy.py" --ambiente <teste|producao> --verificar --files "src/cls/A/B.cls,src/oth/ibtech/icfpages/x/y.csp"
```

O que confere (detalhes em `acentuacao.py`):

- **Arquivos locais** — ERRO (bloqueia): arquivo fora de UTF-8 (salvo como Windows-1252/Latin-1), texto corrompido (`ç` virou dois caracteres, ex.: `Ã` + `§`), acento já perdido (`�` no lugar da letra). AVISO: possível acento que virou `?`, caractere fora do Latin-1 (aspas curvas, travessão, reticências — servidor Caché 8-bit troca por `?`), BOM, página CSP/classe `%CSP.Page` sem charset explícito, `<csp:content>` e `<meta>` com charsets diferentes. <!-- acentuacao: ignorar -->
- **Servidor** — se é Unicode ou 8-bit (pela versão da API Atelier).
- **Versão atual no servidor de destino** — INFO se o servidor já está hoje com acento quebrado (o deploy corrige); AVISO se uma palavra acentuada no servidor chegaria sem acento (`Usuário` → `Usuario`).

Se houver **ERRO**: não seguir para a aprovação. Mostrar os problemas e:

1. Para o que é corrigível (Windows-1252, texto corrompido, BOM), mostrar a prévia: `python "<base directory>/acentuacao.py" --corrigir <arquivos>` (não grava).
2. Perguntar com AskUserQuestion: aplicar a correção / corrigir manualmente / cancelar. Só com aprovação, rodar com `--corrigir --aplicar` e repetir o `--verificar`.
3. Acento já perdido (`�`, `?`) não tem correção automática: redigitar copiando o texto da homologação. <!-- acentuacao: ignorar -->
4. Arquivo corrigido precisa ser commitado (`/dev-utils:dev-commit-push`) — lembrar o usuário. Se o arquivo estava corrompido no repositório, o outro servidor (testes ou produção) provavelmente também está: perguntar se quer reenviar para lá.

Falso positivo: o usuário pode marcar a linha com um comentário contendo `acentuacao: ignorar`. Seguir com ERRO só com aprovação explícita, usando `--ignorar-acentuacao` no passo 3.

**AVISOs** não bloqueiam, mas entram no resumo do passo 2 para o usuário decidir.

## 2. Aprovar

Mostrar ao usuário a lista de itens, o **ambiente e o servidor de destino** (linha `Destino:` do `--destino`, em destaque: **TESTES** ou **PRODUÇÃO**) e o **resultado da verificação de acentuação** (ok / quantos avisos, com um resumo de cada um). Usar AskUserQuestion com o ambiente na pergunta (ex.: `Enviar estes N itens para PRODUÇÃO (host)?`): aprovar / editar lista / trocar o destino / cancelar. Sem aprovação explícita, não prosseguir — em PRODUÇÃO, nunca.

## 3. Executar

Usar o caminho absoluto de `deploy.py` mostrado em "Base directory for this skill", com o diretório de trabalho na raiz do repo alvo:

```bash
python "<base directory>/deploy.py" --ambiente <teste|producao> --files "src/cls/A/B.cls,src/oth/ibtech/icfpages/x/y.csp"
```

Ou com itens já mapeados:

```bash
python "<base directory>/deploy.py" --ambiente <teste|producao> --items "IBTech.A.B.cls,/ibtech/icfpages/x/y.csp"
```

O script repete a verificação do passo 1.1 (bloqueia se surgir ERRO) e acrescenta três checagens no servidor:

- **Sonda, antes de tocar nos itens reais**: grava um documento temporário com todos os caracteres acentuados que serão enviados, lê de volta e apaga — classe `Temp.ClaudeSondaEnc` (se houver classe/rotina no deploy) e página `zzClaudeSondaEnc.csp` na pasta da primeira CSP (se houver página). Se o servidor devolver algum caractere trocado, o deploy é bloqueado antes do backup e do envio, mostrando cada troca (ex.: `'“' U+201C → '?'`). Se a sonda não puder ser gravada, sai um AVISO de teste inconclusivo e o deploy segue (a conferência pós-gravação ainda protege).
- **Conferência pós-gravação**: depois do PUT de cada item, lê de volta e compara as palavras acentuadas. Divergência **cancela a compilação** e mostra o caminho do backup para rollback (em produção).
- **Páginas CSP compiladas**: depois de compilar, localiza a classe gerada de cada CSP (parâmetro `CSPURL`) e procura texto corrompido nela, informando também o charset de saída. Se achar, termina com ALERTA (código de saída 1): a página já está no ar com acento quebrado — avisar o usuário na hora e oferecer o rollback. Se a classe gerada não for localizada, só informa (conferir a tela manualmente).

Em seguida o script: valida conexão, **em PRODUÇÃO gera backup XML da versão atual** dos itens (rollback) em `<raiz do repo>/.claude/dev-deploy/backups/AAAAMMDD_HHMMSS_<PacoteRaiz>.xml` (ex.: `20260710_101437_IBTech.Ca.CPPA.xml`; pacote raiz comum das classes, ou pasta comum dos CSP se só houver página), envia cada documento (PUT com `ignoreConflict=1`), compila tudo (`flags=cuk`) e aborta no primeiro erro, mostrando a saída do compilador.

Sobre o backup (só em produção):
- No servidor de **testes** não há backup — o script avisa e segue direto para o envio
- Itens que ainda não existem no servidor de destino são apenas avisados (item novo, sem versão anterior)
- `--no-backup` pula a etapa (usar só se o usuário pedir)
- Retenção: mantém só os 3 backups mais recentes na pasta — a cada novo backup, os mais antigos são apagados automaticamente
- Rollback: importar o XML via Studio ou `$system.OBJ.Load("caminho.xml","cuk")` no servidor
- Backups ficam só no repo alvo, fora do plugin — cada repositório mantém os seus

## 4. Pós-deploy

- Se alguma classe `*.Utils` com `buildMenu` estiver no deploy, perguntar se deve regravar o menu e rodar:
  ```bash
  python "<base directory>/deploy.py" --ambiente <teste|producao> --build-menu IBTech.Ca.CCQ.Utils
  ```
  (cria classe temporária `Temp.ClaudeRunBuildMenu` com SqlProc, executa via SQL e remove a classe)
- Consultas SQL de verificação: `deploy.py --ambiente <teste|producao> --query "SELECT ..."` (somente leitura por padrão; UPDATEs exigem aprovação do usuário no chat)

## 5. Confirmar resultado

Reportar: ambiente e servidor de destino, itens enviados, resultado da verificação de acentuação (sonda, conferência pós-gravação e páginas CSP compiladas), saída de compilação ("Compilation finished successfully"), e o que foi executado no pós-deploy. Lembrar o usuário de testar a tela no servidor de destino — conferindo os textos acentuados. Se o destino foi **testes**, perguntar se, depois de validado, quer repetir o deploy para **produção** (nova rodada a partir do passo 0).

## 6. Artefato (Claude Artifact)

Se o projeto tiver um Artefato publicado associado (URL `https://claude.ai/code/artifact/...` referenciada em README, docs, CLAUDE.md, memória do projeto ou mencionada pelo usuário na conversa), perguntar ao usuário se deseja atualizá-lo com o resultado deste deploy. Ex.: `https://claude.ai/code/artifact/06cd525f-77c1-4215-8267-a9feee6e9b2f`.

- Se sim: usar a ferramenta Artifact com `action: "publish"` e o mesmo `url`, apontando pro arquivo local correspondente (não criar artefato novo).
- Se não souber a URL do artefato, usar `action: "list"` pra localizar antes de perguntar.
- Nunca atualizar sem confirmação explícita do usuário.

## Regras

- Destino sempre escolhido pelo usuário a cada rodada (passo 0) — nunca supor testes nem produção, nem reaproveitar a escolha de uma rodada anterior
- Para PRODUÇÃO, só deployar o que já está compilando sem erro no servidor de testes (perguntar se não souber)
- Configurações de DADOS (registros em tabelas, ex.: `tipoConsulta` de campos do boletim) não vão via deploy — tratar via `--query` com aprovação ou pela tela do sistema
- Erro de compilação no servidor: reportar imediatamente com a mensagem exata; não tentar "consertar" direto no servidor
- Acentuação: nunca pular o passo 1.1; `--ignorar-acentuacao` só com aprovação explícita do usuário depois de ver os problemas. Arquivo fora de UTF-8 bloqueia sempre (não há como enviar sem estragar os acentos). Corrigir sempre no arquivo local (e commitar), nunca direto no servidor
- Os documentos temporários da sonda (`Temp.ClaudeSondaEnc`, `zzClaudeSondaEnc.csp`) são apagados pelo próprio script; se ele avisar que não conseguiu apagar, avisar o usuário para remover manualmente
- API observações técnicas: nome de CSP na URL usa barras LITERAIS (não %2F); classes usam nome com pontos
