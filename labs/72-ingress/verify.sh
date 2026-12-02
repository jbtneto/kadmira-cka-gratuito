#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=vitrine

host() {
  igual "$(jp $ns ingress/site '{.spec.ingressClassName}')" traefik &&
    igual "$(entrada loja.exemplo.local /)" loja && igual "$(entrada loja.exemplo.local /produtos/1)" loja
}
checa host "O Ingress site (classe traefik) precisa entregar loja.exemplo.local na aplicação loja. Testei com curl e o cabeçalho Host." host

caminho() {
  igual "$(entrada loja.exemplo.local /blog)" blog && igual "$(entrada loja.exemplo.local /blog/post-1)" blog &&
    igual "$(entrada loja.exemplo.local /)" loja
}
checa caminho "loja.exemplo.local/blog (e o que vier abaixo) precisa chegar na aplicação blog, e / continuar na loja." caminho

legado() {
  igual "$(jp $ns ingress/legado '{.spec.rules[0].host}')" legado.exemplo.local && igual "$(entrada legado.exemplo.local /)" loja
}
checa legado "O Ingress legado precisa responder em legado.exemplo.local com a aplicação loja." legado

fim "Um endereço de entrada, várias aplicações: host e caminho decidem o destino."
