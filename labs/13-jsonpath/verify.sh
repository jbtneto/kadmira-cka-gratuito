#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=inventario
d="$home/13"
limpo() { sed 's/[[:space:]]*$//' "$1" 2>/dev/null | grep -v '^$'; }

imagens() {
  igual "$(limpo "$d/imagens.txt")" "$(kubectl -n $ns get pods -o jsonpath='{range .items[*]}{range .spec.containers[*]}{.image}{"\n"}{end}{end}' | sort -u)"
}
checa imagens "imagens.txt precisa ter cada imagem usada em inventario uma vez só, uma por linha, em ordem alfabética." imagens

por_no() {
  local p n
  [ "$(limpo "$d/pods-por-no.txt" | wc -l | tr -d ' ')" = "$(kubectl -n $ns get pods --no-headers | wc -l | tr -d ' ')" ] || return 1
  kubectl -n $ns get pods -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.spec.nodeName}{"\n"}{end}' |
    while read -r p n; do grep -qE "^$p[[:space:]]+$n[[:space:]]*\$" "$d/pods-por-no.txt" || exit 1; done
}
checa pods-por-no "pods-por-no.txt precisa ter uma linha por pod de inventario: nome do pod, espaço, nome do nó. Sem cabeçalho." por_no

checa mais-antigo "mais-antigo.txt precisa ter só o nome do pod mais antigo do namespace." \
  igual "$(tr -d '[:space:]' < "$d/mais-antigo.txt" 2>/dev/null)" pioneiro

ips() {
  igual "$(limpo "$d/ips-nos.txt" | sort)" "$(kubectl get nodes -o jsonpath='{range .items[*]}{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}{end}' | sort)"
}
checa ips "ips-nos.txt precisa ter o InternalIP de cada nó, um por linha, e nada mais." ips

nao_rodando() { igual "$(limpo "$d/nao-rodando.txt" | sed 's#^pod/##')" fantasma; }
checa nao-rodando "nao-rodando.txt precisa ter só o nome do pod que não está Running." nao_rodando

fim "Cinco respostas no formato certo. Na prova, o formato do arquivo é parte da tarefa."
