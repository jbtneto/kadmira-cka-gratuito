#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=seguro
d="$home/74"
do_secret() { jp $ns secret/loja-tls '{.data.tls\.crt}' | base64 -d 2>/dev/null; }

secret() {
  igual "$(jp $ns secret/loja-tls '{.type}')" kubernetes.io/tls &&
    igual "$(do_secret | openssl x509 -noout -fingerprint 2>/dev/null)" "$(openssl x509 -in "$d/tls.crt" -noout -fingerprint)"
}
checa secret "O Secret loja-tls precisa ser do tipo kubernetes.io/tls e conter o certificado de ~/cka/74/tls.crt." secret

https() {
  igual "$(jp $ns ingress/loja '{.spec.tls[0].secretName}')" loja-tls &&
    igual "$(entrada_tls loja.seguro.local / "$d/tls.crt")" loja
}
checa https "O Ingress loja precisa declarar tls com o Secret loja-tls, e https://loja.seguro.local precisa responder 'loja' apresentando esse certificado (testei sem ignorar o certificado)." https

checa validade "O arquivo ~/cka/74/validade.txt precisa ter a data de expiração do certificado (a saída de openssl x509 -noout -enddate)." \
  sh -c "grep -qF \"\$(openssl x509 -in '$d/tls.crt' -noout -enddate | cut -d= -f2)\" '$d/validade.txt'"

fim "HTTPS no ar: o certificado mora num Secret e o Ingress só aponta para ele."
