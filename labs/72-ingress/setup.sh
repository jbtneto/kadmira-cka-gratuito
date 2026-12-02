#!/usr/bin/env bash
# Duas aplicações e um Ingress "legado" com a classe errada e a porta errada. Garante o controlador (Traefik).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns vitrine; }
limpar
[ "${1:-}" = limpar ] && exit 0
garante_traefik
kubectl create namespace vitrine
cria_app_eco vitrine loja 2
cria_app_eco vitrine blog 1
cat <<'YAML' | kubectl -n vitrine apply -f -
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata: { name: legado }
spec:
  ingressClassName: nginx
  rules:
    - host: legado.exemplo.local
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service: { name: loja, port: { number: 8080 } }
YAML
