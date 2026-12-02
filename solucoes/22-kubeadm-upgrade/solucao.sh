#!/usr/bin/env bash
# Solução comentada do lab 22, seguindo a página "Upgrading kubeadm clusters" da documentação.
# ATENÇÃO: este lab só roda com o kind instalado e ainda não passou pelo teste automático (ver PRODUCAO.md).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
export KUBECONFIG="$KUBEADM_KUBECONFIG"
cp="$KUBEADM_CLUSTER-control-plane"
w="$KUBEADM_CLUSTER-worker"
alvo="$KUBEADM_VERSAO_ALVO"          # v1.37

repo() { # aponta o repositório apt do nó para a versão menor nova
  docker exec "$1" sh -c "
    curl -fsSL https://pkgs.k8s.io/core:/stable:/$alvo/deb/Release.key -o /etc/apt/keyrings/kubernetes-apt-keyring.asc
    sed -i 's#/stable:/v[0-9.]*/deb/#/stable:/$alvo/deb/#' /etc/apt/sources.list.d/kubernetes.list
    apt-get update -qq"
}

# ---------- CONTROL PLANE ----------
# 1) Repositório novo e descoberta da versão exata do pacote.
repo "$cp"
pacote="$(docker exec "$cp" sh -c "apt-cache madison kubeadm | awk '{print \$3}' | head -1")"   # ex.: 1.37.2-1.1
versao="v${pacote%%-*}"                                                                          # ex.: v1.37.2
echo "pacote $pacote, versão $versao"

# 2) Atualiza SÓ o kubeadm. (na prova: apt-mark unhold kubeadm antes, apt-mark hold depois)
docker exec "$cp" sh -c "apt-get install -y --allow-change-held-packages kubeadm=$pacote && kubeadm version -o short"

# 3) Plano e aplicação. O apply troca as imagens dos static pods do control plane, um a um.
docker exec "$cp" kubeadm upgrade plan --ignore-preflight-errors=all
docker exec "$cp" kubeadm upgrade apply "$versao" -y --ignore-preflight-errors=all

# 4) Drain, kubelet e kubectl novos, restart, uncordon.
kubectl drain "$cp" --ignore-daemonsets --delete-emptydir-data
# O pacote do kubelet traz um /etc/default/kubelet e o nó já tem o seu: sem terminal, o apt para na pergunta
# "manter ou trocar?". --force-confold mantém o arquivo do nó (no terminal, a resposta é N, o padrão).
docker exec "$cp" sh -c "apt-get install -y --allow-change-held-packages -o Dpkg::Options::=--force-confold kubelet=$pacote kubectl=$pacote &&
  systemctl daemon-reload && systemctl restart kubelet"
kubectl uncordon "$cp"
espera 180 sh -c "kubectl get node $cp -o jsonpath='{.status.nodeInfo.kubeletVersion}' | grep -q '^$alvo\.'"

# ---------- WORKER ----------
repo "$w"
docker exec "$w" sh -c "apt-get install -y --allow-change-held-packages kubeadm=$pacote"
# No worker é "upgrade node": só atualiza a configuração local do kubelet.
docker exec "$w" kubeadm upgrade node --ignore-preflight-errors=all
kubectl drain "$w" --ignore-daemonsets --delete-emptydir-data
docker exec "$w" sh -c "apt-get install -y --allow-change-held-packages -o Dpkg::Options::=--force-confold kubelet=$pacote kubectl=$pacote &&
  systemctl daemon-reload && systemctl restart kubelet"
kubectl uncordon "$w"

espera 180 sh -c "kubectl get node $w -o jsonpath='{.status.nodeInfo.kubeletVersion}' | grep -q '^$alvo\.'"
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl -n loja rollout status deploy/loja --timeout=180s
kubectl get nodes
