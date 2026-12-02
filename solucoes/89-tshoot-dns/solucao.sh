#!/usr/bin/env bash
# Solução comentada do lab 89.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

# Pelo ClusterIP a aplicação responde: rede de pods e kube-proxy estão bons. O problema é só o nome.
ip_svc="$(kubectl -n diagnostico get svc web -o jsonpath='{.spec.clusterIP}')"
kubectl -n diagnostico exec cliente -- wget -qO- -T 3 "http://$ip_svc"
kubectl -n diagnostico exec cliente -- nslookup web || true

# O resolv.conf do pod aponta para o ClusterIP do Service kube-dns. Então: o Service tem endpoints?
kubectl -n kube-system get deploy coredns
kubectl -n kube-system get endpointslices -l kubernetes.io/service-name=kube-dns

# 1) Primeiro defeito: o Deployment do CoreDNS está com 0 réplicas.
kubectl -n kube-system scale deploy coredns --replicas=2
kubectl -n kube-system rollout status deploy/coredns --timeout=180s

# 2) Os pods subiram e o Service continua sem endpoints: segundo defeito. O seletor do Service não bate
#    com os labels dos pods.
kubectl -n kube-system get svc kube-dns -o jsonpath='{.spec.selector}{"\n"}'
kubectl -n kube-system get pods -l k8s-app=kube-dns --show-labels
kubectl -n kube-system patch svc kube-dns --type=merge -p '{"spec":{"selector":{"k8s-app":"kube-dns"}}}'

# 3) Confere pelo nome.
espera 60 sh -c "kubectl -n diagnostico exec cliente -- wget -qO- -T 3 http://web | grep -qx web"
kubectl -n diagnostico exec cliente -- wget -qO- -T 3 http://web
