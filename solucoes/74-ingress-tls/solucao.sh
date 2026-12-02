#!/usr/bin/env bash
# Solução comentada do lab 74.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=seguro
d="$home/74"

# 1) Secret do tipo TLS: tem sempre as chaves tls.crt e tls.key. O comando valida que os dois combinam.
kubectl -n $ns create secret tls loja-tls --cert="$d/tls.crt" --key="$d/tls.key"

# 2) No create ingress, ",tls=<secret>" no fim da regra escreve a seção spec.tls com o host e o Secret.
#    O Secret precisa estar no mesmo namespace do Ingress.
kubectl -n $ns create ingress loja --class=traefik --rule='loja.seguro.local/*=loja:80,tls=loja-tls'
kubectl -n $ns get ingress loja -o jsonpath='{.spec.tls}'; echo

# 3) O certificado dentro do Secret está em base64. Decodifica e pergunta a validade ao openssl.
kubectl -n $ns get secret loja-tls -o jsonpath='{.data.tls\.crt}' | base64 -d | openssl x509 -noout -enddate > "$d/validade.txt"
cat "$d/validade.txt"

sleep 5
entrada_tls loja.seguro.local / "$d/tls.crt"
