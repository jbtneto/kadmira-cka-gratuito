#!/usr/bin/env bash
# Solução comentada do lab 72.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=vitrine

# 1) e 2) kubectl create ingress escreve o YAML por você. O * no fim do caminho vira pathType: Prefix.
#    A regra mais específica (/blog) ganha da mais genérica (/), não importa a ordem.
kubectl -n $ns create ingress site --class=traefik \
  --rule='loja.exemplo.local/*=loja:80' \
  --rule='loja.exemplo.local/blog*=blog:80'

# 3) Dois defeitos: a classe "nginx" não existe neste cluster (nenhum controlador adota o Ingress)
#    e o Service loja escuta na 80, não na 8080.
kubectl get ingressclass
kubectl -n $ns patch ingress legado --type=json -p='[
  {"op":"replace","path":"/spec/ingressClassName","value":"traefik"},
  {"op":"replace","path":"/spec/rules/0/http/paths/0/backend/service/port/number","value":80}]'

sleep 5
entrada loja.exemplo.local /
entrada loja.exemplo.local /blog
entrada legado.exemplo.local /
