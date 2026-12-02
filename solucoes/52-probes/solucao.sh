#!/usr/bin/env bash
# Solução comentada do lab 52.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=central

# 1) Probes. Readiness tira o pod do Service enquanto falha; liveness reinicia o container.
kubectl -n $ns patch deploy atendimento --type=strategic -p '
spec:
  template:
    spec:
      containers:
        - name: nginx
          readinessProbe:
            httpGet: { path: /, port: 80 }
            periodSeconds: 5
          livenessProbe:
            httpGet: { path: /, port: 80 }
            initialDelaySeconds: 5
            periodSeconds: 10
'
kubectl -n $ns rollout status deploy/atendimento --timeout=180s

# 2) A liveness procura /tmp/vivo, mas a aplicação cria /tmp/pronto. A aplicação está saudável;
#    a pergunta é que está errada. Corrige o caminho, mantendo a probe.
kubectl -n $ns patch deploy faturamento --type=json \
  -p='[{"op":"replace","path":"/spec/template/spec/containers/0/livenessProbe/exec/command","value":["cat","/tmp/pronto"]}]'
kubectl -n $ns rollout status deploy/faturamento --timeout=120s
