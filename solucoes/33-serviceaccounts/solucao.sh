#!/usr/bin/env bash
# Solução comentada do lab 33.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=monitor

# 1) A conta e o pod que a usa. Sem serviceAccountName, o pod usaria a conta default do namespace.
kubectl -n $ns create serviceaccount coletor
kubectl -n $ns run agente --image="$IMG_BUSYBOX" --overrides='{"spec":{"serviceAccountName":"coletor"}}' --command -- sleep 360000
kubectl -n $ns wait --for=condition=Ready pod/agente --timeout=120s

# 2) Nó é recurso do cluster: Role e RoleBinding não servem. ClusterRole define o quê, ClusterRoleBinding define quem.
kubectl create clusterrole leitor-de-nos --verb=get,list,watch --resource=nodes
#    O sujeito de uma ServiceAccount é sempre <namespace>:<nome>.
kubectl create clusterrolebinding coletor-nos --clusterrole=leitor-de-nos --serviceaccount=$ns:coletor
kubectl auth can-i list nodes --as=system:serviceaccount:$ns:coletor
kubectl auth can-i delete nodes --as=system:serviceaccount:$ns:coletor || true

# 3) Token sob demanda, com validade. Não existe mais Secret de token criado automaticamente.
kubectl -n $ns create token coletor --duration=1h > "$home/33/token.txt"
