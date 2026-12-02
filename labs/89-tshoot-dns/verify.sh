#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
checa coredns "O Deployment coredns precisa ter 2 réplicas prontas." igual "$(jp kube-system deploy/coredns '{.status.readyReplicas}')" 2
service() {
  igual "$(jp kube-system svc/kube-dns '{.spec.selector.k8s-app}')" kube-dns &&
    [ "$(kubectl -n kube-system get endpointslices -l kubernetes.io/service-name=kube-dns -o jsonpath='{range .items[*]}{range .endpoints[*]}{.addresses[0]}{"\n"}{end}{end}' 2>/dev/null | grep -c .)" -ge 2 ]
}
checa service "O Service kube-dns precisa selecionar os pods do CoreDNS (k8s-app=kube-dns) e ter pelo menos 2 endpoints." service
resolve() { kubectl -n diagnostico exec cliente -- nslookup web.diagnostico.svc.cluster.local >/dev/null 2>&1 && igual "$(kubectl -n diagnostico exec cliente -- wget -qO- -T 3 http://web 2>/dev/null)" web; }
checa resolve "O pod cliente precisa resolver web e receber 'web' em http://web." resolve
fim "DNS de volta. Os dois defeitos estavam em kube-system, não na aplicação."
