#!/usr/bin/env bash
# Solução comentada do lab 03.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

# 1) Pod com label: `run` cria um pod só; --labels evita editar depois.
kubectl -n treino run web --image=nginx:1.27-alpine --labels=camada=front

# 2) Deployment + Service. `expose` copia o seletor do Deployment: não há como errar o label.
kubectl -n treino create deployment api --image=nginx:1.27-alpine --replicas=3
kubectl -n treino expose deployment api --port=80
kubectl -n treino rollout status deployment/api --timeout=120s
kubectl -n treino wait --for=condition=Ready pod/web --timeout=120s

# 3) --dry-run=client -o yaml: o kubectl monta o objeto e imprime, sem falar com o cluster.
#    Tudo depois de `--` é o comando do container.
kubectl create job relatorio --image=busybox:1.37 --dry-run=client -o yaml -- date > "$home/03/job.yaml"

# 4) custom-columns é o jeito mais curto de montar uma tabela com os campos que você quer.
kubectl get nodes --no-headers \
  -o custom-columns=NOME:.metadata.name,VERSAO:.status.nodeInfo.kubeletVersion > "$home/03/nos.txt"
