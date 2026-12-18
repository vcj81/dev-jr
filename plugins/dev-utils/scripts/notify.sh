#!/bin/sh
# macOS: som + banner na Central de Notificacoes. Em outro sistema, sai em silencio.
[ "$(uname -s)" = "Darwin" ] || exit 0

# o som sai pelo afplay para tocar mesmo se o banner estiver bloqueado nos Ajustes
afplay /System/Library/Sounds/Glass.aiff >/dev/null 2>&1 &

# a mensagem vai como argumento (e nao dentro do script) para aspas nao quebrarem o AppleScript
osascript - "${1:-Claude Code}" >/dev/null 2>&1 <<'APPLESCRIPT'
on run argv
    display notification (item 1 of argv) with title "Claude Code"
end run
APPLESCRIPT
wait
exit 0
