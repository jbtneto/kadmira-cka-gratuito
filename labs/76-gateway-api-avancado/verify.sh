#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=rotas
aceita() { igual "$(jp $ns "httproute/$1" '{.status.parents[0].conditions[?(@.type=="Accepted")].status}')" True; }
peso() { jp $ns httproute/canario "{.spec.rules[0].backendRefs[?(@.name==\"$1\")].weight}"; }

canario() {
  local i v1=0 v2=0 r ip
  aceita canario && igual "$(peso loja-v1)" 80 && igual "$(peso loja-v2)" 20 || return 1
  ip="$(jp traefik svc/traefik '{.spec.clusterIP}')"
  r="$(no "$CP" sh -c "for i in \$(seq 1 60); do curl -s -m 5 -H 'Host: canario.exemplo.local' http://$ip/; done")"
  v1="$(echo "$r" | grep -c loja-v1)"; v2="$(echo "$r" | grep -c loja-v2)"
  [ "$v2" -ge 1 ] && [ "$v1" -gt "$v2" ]
}
checa canario "A HTTPRoute canario precisa ter os pesos 80 (loja-v1) e 20 (loja-v2); em 60 requisições, as duas versões precisam aparecer, com mais respostas da v1." canario

cabecalho() {
  local ip
  ip="$(jp traefik svc/traefik '{.spec.clusterIP}')"
  aceita cabecalho && igual "$(curl_no -H 'Host: loja.exemplo.local' -H 'x-versao: v2' "http://$ip/")" loja-v2 &&
    igual "$(curl_no -H 'Host: loja.exemplo.local' "http://$ip/")" loja-v1 &&
    igual "$(curl_no -H 'Host: loja.exemplo.local' -H 'x-versao: v1' "http://$ip/")" loja-v1
}
checa cabecalho "Em loja.exemplo.local, requisições com o cabeçalho x-versao: v2 precisam chegar na loja-v2 e as demais na loja-v1." cabecalho

https() {
  jp $ns gateway/rotas-gw '{.spec.listeners[*].protocol}' | grep -qw HTTPS &&
    jp $ns gateway/rotas-gw '{.spec.listeners[*].protocol}' | grep -qw HTTP &&
    igual "$(jp $ns secret/rotas-tls '{.type}')" kubernetes.io/tls && aceita seguro &&
    igual "$(entrada_tls seguro.exemplo.local / "$home/76/tls.crt")" loja-v1
}
checa https "O Gateway rotas-gw precisa manter o listener HTTP e ganhar um HTTPS (443) com o Secret rotas-tls, e https://seguro.exemplo.local precisa responder loja-v1 com esse certificado." https

fim "Peso, cabeçalho e TLS: o que no Ingress era anotação de fabricante, aqui é campo da API."
