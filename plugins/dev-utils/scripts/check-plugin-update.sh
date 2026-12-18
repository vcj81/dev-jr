#!/bin/sh
# Equivalente ao check-plugin-update.ps1 para macOS/Linux: compara a versao carregada
# com a do origin/main da marketplace e, se houver versao nova, atualiza o plugin.
# Mudou a regra aqui? Mudar tambem no .ps1.

# sem isso o git pararia pedindo usuario/senha e travaria o inicio da sessao
export GIT_TERMINAL_PROMPT=0

raiz=$(cd "$(dirname "$0")/.." && pwd) || exit 0
mkt="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/marketplaces/dev-jr"
[ -d "$mkt" ] || exit 0

json_escape() { printf '%s' "$1" | tr '\n\r\t' '   ' | sed 's/\\/\\\\/g; s/"/\\"/g'; }

# $1 = contexto para o Claude, $2 = aviso visivel para o usuario (opcional)
saida() {
    printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}' "$(json_escape "$1")"
    [ -n "$2" ] && printf ',"systemMessage":"%s"' "$(json_escape "$2")"
    printf '}\n'
}

# valor do primeiro campo "$1" (texto) do JSON recebido na entrada
campo() { sed -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1; }

# verdadeiro se a versao $1 for maior que a $2 (compara numero a numero: 2.10.0 > 2.9.0)
versao_maior() {
    awk -v a="$1" -v b="$2" 'BEGIN {
        n = split(a, x, "."); m = split(b, y, "."); if (m > n) n = m
        for (i = 1; i <= n; i++) { if (x[i]+0 > y[i]+0) exit 0; if (x[i]+0 < y[i]+0) exit 1 }
        exit 1
    }'
}

# com a extensao do VS Code o claude nao fica no PATH: o Claude Code informa o proprio
# executavel em CLAUDE_CODE_EXECPATH
achar_claude() {
    for c in "$(command -v claude 2>/dev/null)" "$CLAUDE_CODE_EXECPATH" "$HOME/.local/bin/claude" \
             /opt/homebrew/bin/claude /usr/local/bin/claude; do
        if [ -n "$c" ] && [ -x "$c" ]; then printf '%s' "$c"; return; fi
    done
}

git -C "$mkt" fetch origin main --quiet 2>/dev/null
atrasos=$(git -C "$mkt" rev-list HEAD..origin/main --count 2>/dev/null)
atual=$(campo version < "$raiz/.claude-plugin/plugin.json")
nova=$(git -C "$mkt" show origin/main:plugins/dev-utils/.claude-plugin/plugin.json 2>/dev/null | campo version)

tem_nova=
[ -n "$atual" ] && [ -n "$nova" ] && versao_maior "$nova" "$atual" && tem_nova=1
[ "${atrasos:-0}" -gt 0 ] || [ -n "$tem_nova" ] || exit 0

manual="/plugin marketplace update dev-jr e /plugin update dev-utils"
claude=$(achar_claude)
if [ -z "$claude" ]; then
    [ -n "$tem_nova" ] && saida "Ha versao nova do plugin dev-utils ($atual -> $nova), mas o comando claude nao foi encontrado para atualizar sozinho. Avise o usuario e sugira rodar $manual."
    exit 0
fi
[ -n "$CLAUDE_PROJECT_DIR" ] && cd "$CLAUDE_PROJECT_DIR"

[ "${atrasos:-0}" -gt 0 ] && "$claude" plugin marketplace update dev-jr >/dev/null 2>&1 </dev/null
[ -n "$tem_nova" ] || exit 0

atualizados=
falhas=
for escopo in user project local; do
    r=$("$claude" plugin update dev-utils@dev-jr --scope "$escopo" --json 2>/dev/null </dev/null | tail -n 1)
    if [ -z "$r" ]; then
        falhas="${falhas:+$falhas; }$escopo: sem resposta do claude"
    elif [ "$(printf '%s' "$r" | campo updateOutcome)" = "updated" ]; then
        atualizados="${atualizados:+$atualizados, }$escopo ($(printf '%s' "$r" | campo oldVersion) -> $(printf '%s' "$r" | campo newVersion))"
    elif [ "$(printf '%s' "$r" | campo outcome)" = "failed" ] &&
         [ "$(printf '%s' "$r" | campo failureCode)" != "not_installed_at_scope" ]; then
        falhas="${falhas:+$falhas; }$escopo: $(printf '%s' "$r" | campo message)"
    fi
done

if [ -n "$atualizados" ]; then
    saida "O plugin dev-utils foi atualizado automaticamente: $atualizados. Esta sessao ainda roda a versao $atual; avise o usuario que a versao nova entra com /reload-plugins ou na proxima sessao." \
          "dev-utils atualizado para $nova - rode /reload-plugins para aplicar"
elif [ -n "$falhas" ]; then
    saida "Ha versao nova do plugin dev-utils ($atual -> $nova), mas a atualizacao automatica falhou ($falhas). Avise o usuario e sugira rodar $manual."
else
    saida "A versao $nova do plugin dev-utils ja esta instalada, mas esta sessao carregou a $atual. Avise o usuario para rodar /reload-plugins." \
          "dev-utils $nova ja instalado - rode /reload-plugins para aplicar"
fi
exit 0
