#!/bin/sh
# Equivalente ao load-padroes-projeto.ps1: no SessionStart, o texto que o hook
# escreve na saida entra direto no contexto da sessao (nao precisa montar JSON).
arquivo="$(dirname "$0")/../instrucoes/padroes-projeto.md"
[ -f "$arquivo" ] && cat "$arquivo"
exit 0
