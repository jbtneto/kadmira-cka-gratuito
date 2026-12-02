#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=nomes
ip_painel="$(jp $ns svc/painel '{.spec.clusterIP}')"
consulta() { pod_tmp $ns "dns-$RANDOM" nslookup "$1"; }

resolve() { consulta painel.nomes.svc.cluster.local | grep -q "$ip_painel"; }
checa resolve "De dentro de um pod, painel.nomes.svc.cluster.local ainda não resolve para o ClusterIP do Service." resolve

estatico() { consulta legado.empresa.internal | grep -q '10\.10\.10\.10'; }
checa estatico "De dentro de um pod, legado.empresa.internal precisa resolver para 10.10.10.10." estatico

replicas() {
  igual "$(jp kube-system deploy/coredns '{.spec.replicas}')" 3 && igual "$(jp kube-system deploy/coredns '{.status.readyReplicas}')" 3
}
checa replicas "O Deployment coredns (kube-system) precisa de 3 réplicas prontas." replicas

checa arquivo "O arquivo ~/cka/69/painel.txt precisa ter a saída do nslookup com o ClusterIP do Service painel ($ip_painel)." \
  grep -q "$ip_painel" "$home/69/painel.txt"

fim "DNS de volta, com um nome a mais. Quase todo problema de 'a aplicação não acha o banco' passa por aqui."
