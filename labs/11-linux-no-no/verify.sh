#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

estado() { grep -qx 'active' "$home/11/kubelet.txt" && grep -qx 'enabled' "$home/11/kubelet.txt"; }
checa estado "O arquivo ~/cka/11/kubelet.txt precisa ter duas linhas: active e enabled." estado

servico() { igual "$(no "$W1" systemctl is-active coletor)" active && igual "$(no "$W1" systemctl is-enabled coletor)" enabled; }
checa servico "No nó $W1, o serviço coletor precisa estar active e enabled." servico

containers() {
  local f="$home/11/containers.txt" n
  [ -s "$f" ] || return 1
  for n in $(no "$W1" crictl ps -o json 2>/dev/null | grep '"name"' | sed 's/.*"name": *"\([^"]*\)".*/\1/' | sort -u); do
    grep -q "$n" "$f" || return 1
  done
  grep -q kube-proxy "$f"
}
checa containers "O arquivo ~/cka/11/containers.txt precisa ter o nome de cada container em execução no nó $W1 (o kube-proxy é um deles)." containers

checa kubelet "O nó $W1 precisa anunciar capacidade de 60 pods (kubectl get node -o jsonpath='{.status.capacity.pods}')." \
  igual "$(kubectl get node "$W1" -o jsonpath='{.status.capacity.pods}')" 60

fim "systemctl, journalctl, crictl e um arquivo de configuração: o kit de sobrevivência dentro do nó."
