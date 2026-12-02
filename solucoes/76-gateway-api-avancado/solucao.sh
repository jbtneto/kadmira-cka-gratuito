#!/usr/bin/env bash
# Solução comentada do lab 76.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=rotas
d="$home/76"

# 3a) O certificado vai para um Secret TLS no namespace do Gateway.
kubectl -n $ns create secret tls rotas-tls --cert="$d/tls.crt" --key="$d/tls.key"

cat <<'YAML' | kubectl -n $ns apply -f -
# 3b) Gateway com dois listeners. O apply substitui a lista inteira: o HTTP precisa continuar nela.
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: rotas-gw
spec:
  gatewayClassName: traefik
  listeners:
    - name: http
      protocol: HTTP
      port: 80
    - name: https
      protocol: HTTPS
      port: 443
      tls:
        mode: Terminate           # o Gateway abre o TLS e fala HTTP com o Service
        certificateRefs:
          - name: rotas-tls
---
# 1) Divisão por peso: dois backends na mesma regra.
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: canario
spec:
  parentRefs: [{ name: rotas-gw }]
  hostnames: ["canario.exemplo.local"]
  rules:
    - backendRefs:
        - { name: loja-v1, port: 80, weight: 80 }
        - { name: loja-v2, port: 80, weight: 20 }
---
# 2) Roteamento por cabeçalho: a regra com match mais específico ganha; a regra sem match é o padrão.
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: cabecalho
spec:
  parentRefs: [{ name: rotas-gw }]
  hostnames: ["loja.exemplo.local"]
  rules:
    - matches:
        - headers:
            - { name: x-versao, value: v2 }
      backendRefs:
        - { name: loja-v2, port: 80 }
    - backendRefs:
        - { name: loja-v1, port: 80 }
---
# 3c) A rota escolhe o listener com sectionName: sem isso, ela se liga a todos os listeners do Gateway.
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: seguro
spec:
  parentRefs: [{ name: rotas-gw, sectionName: https }]
  hostnames: ["seguro.exemplo.local"]
  rules:
    - backendRefs:
        - { name: loja-v1, port: 80 }
YAML
sleep 8
kubectl -n $ns get gateway,httproute
entrada_tls seguro.exemplo.local / "$d/tls.crt"
