#!/bin/sh
# Uso: run-hook.sh <nome-do-script> [mensagem]
# Windows (Git Bash) -> <nome>.ps1 via PowerShell | macOS e Linux -> <nome>.sh
dir=$(dirname "$0")
nome=$1
shift

case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*)
        if [ $# -gt 0 ]; then
            exec powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$dir/$nome.ps1" -Message "$1"
        fi
        exec powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$dir/$nome.ps1"
        ;;
    *)
        exec sh "$dir/$nome.sh" "$@"
        ;;
esac
