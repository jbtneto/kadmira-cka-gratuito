#!/usr/bin/env bash
# Solução comentada do lab 27.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
d="$home/27"
MAN=/etc/kubernetes/manifests

# 1) O manifesto do apiserver diz qual é o certificado de servidor. Não decore o caminho.
crt="$(no "$CP" sh -c "grep -- '--tls-cert-file=' $MAN/kube-apiserver.yaml" | sed 's/^[^=]*=//' | tr -d ' \r')"
echo "$crt"
#    Leio o certificado do nó e passo para o openssl daqui (o nó pode não ter openssl).
no "$CP" cat "$crt" | openssl x509 -noout -enddate > "$d/validade.txt"

# 2) Os nomes alternativos: todo nome ou IP pelo qual o apiserver é chamado precisa estar aqui.
no "$CP" cat "$crt" | openssl x509 -noout -ext subjectAltName > "$d/sans.txt"

# 3) O kubelet usa um certificado de CLIENTE para falar com a API. Ele é renovado sozinho e o link
#    kubelet-client-current.pem aponta sempre para o atual.
no "$W1" cat /var/lib/kubelet/pki/kubelet-client-current.pem | openssl x509 -noout -issuer > "$d/emissor-kubelet.txt"

# 4) O etcd tem a própria CA. --trusted-ca-file valida clientes; --peer-trusted-ca-file é entre membros.
no "$CP" sh -c "grep -- '--trusted-ca-file=' $MAN/etcd.yaml" | sed 's/^[^=]*=//' | tr -d ' \r' > "$d/ca-etcd.txt"
cat "$d"/*.txt
