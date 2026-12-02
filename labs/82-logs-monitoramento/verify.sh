#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
d="$home/82"

checa cpu "O arquivo ~/cka/82/mais-cpu.txt precisa ter só o nome do pod (label app=carga) que mais consome CPU." \
  igual "$(tr -d '[:space:]' < "$d/mais-cpu.txt" 2>/dev/null)" carga-b

erros() {
  [ -s "$d/erros.txt" ] && grep -q 'codigo=E42' "$d/erros.txt" && ! grep -v ERRO "$d/erros.txt" | grep -q .
}
checa erros "O arquivo ~/cka/82/erros.txt precisa ter as linhas com ERRO do container auditoria, e nenhuma outra linha." erros

checa anterior "O arquivo ~/cka/82/motivo.txt precisa ter o log da execução anterior do pod caiu (a linha com o motivo)." \
  grep -q 'motivo: arquivo /config/app.yaml' "$d/motivo.txt"

avisos() { grep -q 'BackOff' "$d/avisos.txt" && ! grep -qE '[[:space:]]Normal[[:space:]]' "$d/avisos.txt"; }
checa avisos "O arquivo ~/cka/82/avisos.txt precisa listar os eventos Warning do namespace (deve aparecer o BackOff do pod caiu) e nenhum evento Normal." avisos

fim "Top, logs, logs --previous e events: os quatro comandos que abrem qualquer investigação."
