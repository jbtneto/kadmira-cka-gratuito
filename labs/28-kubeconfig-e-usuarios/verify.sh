#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
d="$home/28"
kc="$d/bia.kubeconfig"
# kb: kubectl usando só o kubeconfig da bia
kb() { KUBECONFIG="$kc" kubectl --request-timeout=8s "$@"; }

csr() {
  igual "$(kubectl get csr bia -o jsonpath='{.status.conditions[?(@.type=="Approved")].status}')" True &&
    igual "$(kubectl get csr bia -o jsonpath='{.spec.signerName}')" kubernetes.io/kube-apiserver-client &&
    openssl x509 -in "$d/bia.crt" -noout -subject | grep -q 'CN *= *bia'
}
checa csr "Esperava o CSR bia aprovado (signer kubernetes.io/kube-apiserver-client) e o certificado emitido em ~/cka/28/bia.crt, com CN=bia." csr

kubeconfig() {
  igual "$(kb config current-context)" 'bia@cka' &&
    igual "$(kb config view --minify -o jsonpath='{.contexts[0].context.user}')" bia &&
    igual "$(kb config view --minify -o jsonpath='{.contexts[0].context.namespace}')" projetos
}
checa kubeconfig "O arquivo ~/cka/28/bia.kubeconfig precisa ter o contexto atual bia@cka, com a usuária bia e o namespace projetos." kubeconfig

acesso() { kb get pods | grep -q vitrine && ! kb get nodes && ! kb -n kube-system get pods; }
checa acesso "Usando só o bia.kubeconfig, 'kubectl get pods' precisa listar os pods de projetos, e 'kubectl get nodes' e os pods de kube-system precisam ser negados." acesso

fim "Usuária criada do zero: certificado para provar quem é, RBAC para dizer o que pode."
