#!/usr/bin/env bash
# Solução comentada do lab 34.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=privado

# O evento do pod mostra o motivo: falha ao baixar a imagem.
kubectl -n $ns describe pod -l app=app | grep -m2 -i "pull" || true

# 1) Secret do tipo docker-registry: o kubectl monta o .dockerconfigjson para você.
kubectl -n $ns create secret docker-registry registro-cred \
  --docker-server=registro.exemplo.local --docker-username=robo --docker-password=s3nh4-do-lab

# 2) imagePullSecrets fica no nível do POD (ao lado de containers). É uma lista de nomes de Secret
#    do MESMO namespace do pod.
kubectl -n $ns patch deployment app -p '{"spec":{"template":{"spec":{"imagePullSecrets":[{"name":"registro-cred"}]}}}}'

# 3) Na ServiceAccount, o campo fica na raiz do objeto. Todo pod novo que usa a conta herda a lista.
kubectl -n $ns patch serviceaccount construtor -p '{"imagePullSecrets":[{"name":"registro-cred"}]}'
kubectl -n $ns get deploy app -o jsonpath='{.spec.template.spec.imagePullSecrets}'
