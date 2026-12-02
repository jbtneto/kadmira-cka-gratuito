#!/usr/bin/env bash
# Um Ingress funcionando, que o aluno deve substituir por Gateway + HTTPRoute.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns portal; }
limpar
[ "${1:-}" = limpar ] && exit 0
garante_traefik
kubectl create namespace portal
cria_app_eco portal loja 2
cria_app_eco portal blog 1
kubectl -n portal create ingress portal --class=traefik \
  --rule='portal.exemplo.local/*=loja:80' --rule='portal.exemplo.local/blog*=blog:80'
espera 60 sh -c "[ \"\$(docker exec -i $CP curl -s -m 5 -H 'Host: portal.exemplo.local' http://\$(kubectl -n traefik get svc traefik -o jsonpath='{.spec.clusterIP}')/)\" = loja ]"
