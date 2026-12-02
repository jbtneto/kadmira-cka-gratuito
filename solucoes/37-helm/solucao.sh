#!/usr/bin/env bash
# Solução comentada do lab 37.
# ATENÇÃO: este lab só roda com o helm instalado e ainda não passou pelo teste automático (ver PRODUCAO.md).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

# 1) Repositório: é só uma URL com um índice de charts.
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm repo update

# 2) Antes de instalar, olhe os valores que o chart aceita (helm show values). O que interessa aqui é `args`.
#    --set com lista usa chaves: args={a,b}. As aspas evitam que o shell interprete as chaves.
helm install metrics-server metrics-server/metrics-server -n kube-system --set 'args={--kubelet-insecure-tls}'
kubectl -n kube-system rollout status deploy/metrics-server --timeout=180s
espera 150 kubectl top nodes

# 3) Upgrade. Sem --reuse-values, o que foi passado no install é esquecido e o args some.
helm upgrade metrics-server metrics-server/metrics-server -n kube-system --reuse-values --set replicas=2
kubectl -n kube-system rollout status deploy/metrics-server --timeout=180s
helm history metrics-server -n kube-system

# 4) Valores definidos por quem instalou (sem --all, não mostra os padrões do chart).
helm get values metrics-server -n kube-system > "$home/37/valores.yaml"
cat "$home/37/valores.yaml"
