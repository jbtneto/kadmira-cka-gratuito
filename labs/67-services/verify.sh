#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=rede

clusterip() {
  igual "$(jp $ns svc/catalogo '{.spec.type}')" ClusterIP && igual "$(jp $ns svc/catalogo '{.spec.ports[0].port}')" 8080 &&
    igual "$(curl_no "http://$(jp $ns svc/catalogo '{.spec.clusterIP}'):8080/")" catalogo
}
checa clusterip "O Service catalogo precisa ser ClusterIP, escutar na 8080 e entregar nos pods do catalogo (porta 80). Testei com curl no ClusterIP." clusterip

nodeport() {
  igual "$(jp $ns svc/catalogo-externo '{.spec.type}')" NodePort && igual "$(jp $ns svc/catalogo-externo '{.spec.ports[0].nodePort}')" 30080 &&
    igual "$(curl_no http://localhost:30080/)" catalogo && igual "$(no "$W1" curl -s -m 5 http://localhost:30080/)" catalogo
}
checa nodeport "O Service catalogo-externo precisa ser NodePort na porta 30080 e responder a partir de qualquer nó." nodeport

checa busca "O Service busca ainda não responde. Testei com curl no ClusterIP dele, porta 80." \
  igual "$(curl_no "http://$(jp $ns svc/busca '{.spec.clusterIP}')/")" busca

ips() {
  local f="$home/67/pods-catalogo.txt" ip n=0
  [ -s "$f" ] || return 1
  for ip in $(kubectl -n $ns get pods -l app=catalogo -o jsonpath='{.items[*].status.podIP}'); do
    grep -qx "[[:space:]]*$ip[[:space:]]*" "$f" || grep -qw "$ip" "$f" || return 1
    n=$((n + 1))
  done
  [ "$n" -ge 2 ] || return 1
  for ip in $(kubectl -n $ns get pods -l app=busca -o jsonpath='{.items[*].status.podIP}'); do
    grep -qw "$ip" "$f" && return 1
  done
  return 0
}
checa ips "O arquivo ~/cka/67/pods-catalogo.txt precisa conter o IP de cada pod do catalogo (e só deles)." ips

fim "Service é seletor + porta. Quando não responde, a resposta está nos endpoints."
