#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
d="$home/27"
MAN=/etc/kubernetes/manifests
arg() { no "$CP" sh -c "grep -- '--$2=' $MAN/$1.yaml | head -1" | sed 's/^[^=]*=//' | tr -d ' \r'; }
crt="$(arg kube-apiserver tls-cert-file)"
cert() { no "$1" cat "$2" 2>/dev/null; }

validade() { grep -qF "$(cert "$CP" "$crt" | openssl x509 -noout -enddate | cut -d= -f2)" "$d/validade.txt"; }
checa validade "Esperava em ~/cka/27/validade.txt a data de expiração (notAfter) do certificado apontado por --tls-cert-file no manifesto do kube-apiserver." validade

sans() {
  local n
  for n in kubernetes.default.svc "$(cert "$CP" "$crt" | openssl x509 -noout -ext subjectAltName 2>/dev/null | grep -oE 'IP Address:[0-9.]+' | head -1 | cut -d: -f2)"; do
    grep -qF "$n" "$d/sans.txt" || return 1
  done
}
checa sans "~/cka/27/sans.txt precisa trazer os nomes alternativos do certificado do apiserver (nomes DNS como kubernetes.default.svc e os endereços IP)." sans

emissor() {
  local cn
  cn="$(cert "$W1" /var/lib/kubelet/pki/kubelet-client-current.pem | openssl x509 -noout -issuer | sed 's/.*CN *= *//; s/,.*//')"
  [ -n "$cn" ] && grep -qF "$cn" "$d/emissor-kubelet.txt"
}
checa emissor "~/cka/27/emissor-kubelet.txt precisa ter o emissor (issuer) do certificado /var/lib/kubelet/pki/kubelet-client-current.pem do nó worker." emissor

checa ca-etcd "~/cka/27/ca-etcd.txt precisa ter o caminho passado em --trusted-ca-file no manifesto do etcd." \
  sh -c "[ -n '$(arg etcd trusted-ca-file)' ] && grep -qxF '$(arg etcd trusted-ca-file)' '$d/ca-etcd.txt'"

fim "Você sabe achar e ler qualquer certificado do cluster."
