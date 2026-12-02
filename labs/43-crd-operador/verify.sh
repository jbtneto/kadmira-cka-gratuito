#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

lista() {
  local f="$home/43/crds.txt" c
  [ -s "$f" ] || return 1
  for c in $(kubectl get crd -o name | grep 'cert-manager\.io$' | sed 's#.*/##'); do grep -q "$c" "$f" || return 1; done
  ! grep -v 'cert-manager\.io' "$f" | grep -q '[a-z]'
}
checa lista-crds "O arquivo ~/cka/43/crds.txt precisa listar todos os CRDs cujo nome termina em cert-manager.io, e só eles." lista

explain() { grep -qi 'organizations' "$home/43/subject.txt" && grep -qi 'subject' "$home/43/subject.txt"; }
checa explain "O arquivo ~/cka/43/subject.txt precisa ter a saída do kubectl explain do campo spec.subject do Certificate." explain

issuer() {
  kubectl get clusterissuer interno -o jsonpath='{.spec.selfSigned}' | grep -q '{' &&
    igual "$(kubectl get clusterissuer interno -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" True
}
checa issuer "O ClusterIssuer interno precisa existir, ser do tipo selfSigned e estar Ready." issuer

certificado() {
  igual "$(jp site certificate/site-tls '{.spec.issuerRef.name}')" interno &&
    igual "$(jp site certificate/site-tls '{.spec.secretName}')" site-tls &&
    jp site certificate/site-tls '{.spec.dnsNames}' | grep -q 'site.exemplo.local' &&
    igual "$(jp site certificate/site-tls '{.status.conditions[?(@.type=="Ready")].status}')" True &&
    igual "$(jp site secret/site-tls '{.type}')" kubernetes.io/tls
}
checa certificado "O Certificate site-tls (namespace site) precisa usar o issuer interno, o dnsName site.exemplo.local, estar Ready e gerar o Secret site-tls." certificado

fim "Você criou dois objetos e o operador fez o resto: gerou a chave, assinou e gravou o Secret."
