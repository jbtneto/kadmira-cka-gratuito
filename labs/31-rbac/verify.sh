#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=financeiro
pode() { [ "$(kubectl auth can-i "$@" 2>/dev/null)" = yes ]; }
sa=system:serviceaccount:$ns:relatorios

leitor() {
  kubectl -n $ns get sa relatorios &&
    pode list pods -n $ns --as=$sa && pode get pods -n $ns --as=$sa && pode watch pods -n $ns --as=$sa &&
    pode get pods --subresource=log -n $ns --as=$sa &&
    ! pode delete pods -n $ns --as=$sa && ! pode list secrets -n $ns --as=$sa &&
    ! pode list pods -n default --as=$sa && ! pode create deployments -n $ns --as=$sa
}
checa sa-leitor "A SA relatorios precisa de get, list e watch em pods e get em pods/log, só em financeiro. Sem delete, sem secrets, sem outros namespaces." leitor

ana() {
  pode list nodes --as=ana && pode get nodes --as=ana &&
    ! pode delete nodes --as=ana && ! pode patch nodes --as=ana && ! pode list secrets -A --as=ana
}
checa usuario-nos "A usuária ana precisa de get e list em nodes (escopo de cluster), sem delete, patch nem acesso a secrets." ana

coletor() {
  pode list configmaps -n $ns --as=system:serviceaccount:$ns:coletor &&
    ! pode list secrets -n $ns --as=system:serviceaccount:$ns:coletor
}
checa coletor "A SA coletor (do namespace financeiro) ainda não lista ConfigMaps. Confira os subjects do RoleBinding." coletor

fim "RBAC no lugar: cada identidade com o mínimo que precisa."
