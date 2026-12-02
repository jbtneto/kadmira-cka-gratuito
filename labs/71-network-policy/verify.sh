#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
# chega <ns> <pod> <url>: o pod consegue a resposta HTTP?
chega() { kubectl -n "$1" exec "$2" -- wget -q -T 3 -O- "$3" >/dev/null 2>&1; }
ip_db="$(jp dados svc/db '{.spec.clusterIP}')"

negar() {
  igual "$(jp dados networkpolicy/negar-tudo '{.spec.podSelector}')" '{}' &&
    jp dados networkpolicy/negar-tudo '{.spec.policyTypes}' | grep -q Ingress &&
    [ -z "$(jp dados networkpolicy/negar-tudo '{.spec.ingress}')" ] &&
    ! chega dados vizinho "http://$ip_db" && ! chega app intruso "http://$ip_db"
}
checa negar "Esperava a política negar-tudo em dados (podSelector vazio, tipo Ingress, sem regras) e que nem o vizinho nem o intruso cheguem ao db." negar

liberar() {
  kubectl -n dados get networkpolicy permitir-api &&
    chega app api "http://$ip_db" && ! chega app intruso "http://$ip_db" && ! chega dados vizinho "http://$ip_db"
}
checa liberar-api "Com a política permitir-api, a api (namespace app) precisa chegar ao db, e o intruso e o vizinho não." liberar

saida() {
  jp app networkpolicy/api-saida '{.spec.policyTypes}' | grep -q Egress &&
    chega app api "http://db.dados" && ! chega app api "http://$(jp publico svc/site '{.spec.clusterIP}')" &&
    chega app intruso "http://site.publico"
}
checa saida "Com a política api-saida (em app), a api precisa alcançar db.dados pelo nome, não pode alcançar o site do namespace publico, e o intruso continua saindo livremente." saida

fim "Banco fechado, API com acesso mínimo nos dois sentidos."
