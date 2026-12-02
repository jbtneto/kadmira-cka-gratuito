#!/usr/bin/env bash
# Solução comentada do lab 87. Tudo o que tem `no "$CP"` é feito dentro do nó do control plane.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
MAN=/etc/kubernetes/manifests/kube-apiserver.yaml

# 1) Sem API, o ponto de partida é o runtime: o container do apiserver existe e está morrendo.
no "$CP" sh -c 'crictl ps -a --name kube-apiserver | head -4' || true
no "$CP" sh -c 'crictl logs $(crictl ps -a --name kube-apiserver -q | head -1) 2>&1 | tail -4' || true

# 2) Um dos erros fala em conexão recusada na porta 2389. O etcd escuta na 2379 (está no manifesto dele).
no "$CP" grep -n 'etcd-servers' "$MAN"
no "$CP" sed -i 's#\(--etcd-servers=https://127.0.0.1\):2389#\1:2379#' "$MAN"

# 3) O outro: "open .../ca-nova.crt: no such file or directory". O arquivo que existe é ca.crt.
no "$CP" grep -n 'client-ca-file' "$MAN"
no "$CP" sed -i 's#-nova\.crt#.crt#' "$MAN"

# 4) O kubelet recria o static pod. Controller-manager e scheduler voltam a falar com a API sozinhos.
espera 300 kubectl --request-timeout=5s get --raw=/readyz
espera 240 sh -c "[ \"\$(kubectl --request-timeout=5s -n socorro get deploy prova -o jsonpath='{.status.readyReplicas}')\" = 2 ]"
kubectl get nodes
