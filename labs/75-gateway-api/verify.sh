#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=portal
cond() { jp $ns "$1" "{.status$2.conditions[?(@.type==\"$3\")].status}"; }

gateway() {
  igual "$(jp $ns gateway/portal-gw '{.spec.gatewayClassName}')" traefik &&
    igual "$(jp $ns gateway/portal-gw '{.spec.listeners[0].port}')" 80 &&
    igual "$(jp $ns gateway/portal-gw '{.spec.listeners[0].protocol}')" HTTP &&
    igual "$(cond gateway/portal-gw '' Accepted)" True && igual "$(cond gateway/portal-gw '' Programmed)" True
}
checa gateway "Esperava o Gateway portal-gw com gatewayClassName traefik, listener HTTP na porta 80 e condições Accepted e Programmed verdadeiras." gateway

rota() {
  igual "$(jp $ns httproute/portal-rota '{.spec.parentRefs[0].name}')" portal-gw &&
    jp $ns httproute/portal-rota '{.spec.hostnames}' | grep -q 'portal.exemplo.local' &&
    igual "$(cond httproute/portal-rota '.parents[0]' Accepted)" True &&
    igual "$(cond httproute/portal-rota '.parents[0]' ResolvedRefs)" True
}
checa rota "Esperava a HTTPRoute portal-rota ligada ao portal-gw, com o hostname portal.exemplo.local, aceita e com os backends resolvidos." rota

migrado() {
  ! kubectl -n $ns get ingress portal >/dev/null 2>&1 &&
    igual "$(entrada portal.exemplo.local /)" loja && igual "$(entrada portal.exemplo.local /blog/post-1)" blog
}
checa migrado "O Ingress portal precisa ser removido, e portal.exemplo.local deve continuar respondendo: / na loja e /blog no blog." migrado

fim "Migração feita. A infraestrutura (Gateway) e as rotas (HTTPRoute) agora são objetos separados."
