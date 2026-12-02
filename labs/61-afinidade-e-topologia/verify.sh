#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=espalha
nos_de() { kubectl -n $ns get pods -l "$1" --field-selector=status.phase=Running -o jsonpath='{range .items[*]}{.spec.nodeName}{"\n"}{end}'; }

separados() {
  igual "$(jp $ns deploy/cache '{.status.readyReplicas}')" 2 &&
    jp $ns deploy/cache '{.spec.template.spec.affinity.podAntiAffinity.requiredDuringSchedulingIgnoredDuringExecution}' | grep -q hostname &&
    igual "$(nos_de app=cache | sort -u | wc -l | tr -d ' ')" 2
}
checa separados "O Deployment cache (label app=cache) precisa de 2 réplicas prontas em nós diferentes, por podAntiAffinity obrigatória com topologyKey kubernetes.io/hostname." separados

juntos() {
  igual "$(jp $ns pod/colado '{.status.phase}')" Running &&
    igual "$(jp $ns pod/colado '{.spec.nodeName}')" "$(jp $ns pod/banco '{.spec.nodeName}')" &&
    jp $ns pod/colado '{.spec.affinity.podAffinity.requiredDuringSchedulingIgnoredDuringExecution}' | grep -q banco &&
    [ -z "$(jp $ns pod/colado '{.spec.nodeSelector}')" ]
}
checa juntos "O pod colado precisa estar Running no mesmo nó do pod banco por podAffinity obrigatória (sem nodeName nem nodeSelector)." juntos

equilibrado() {
  local a b
  igual "$(jp $ns deploy/front '{.status.readyReplicas}')" 4 || return 1
  igual "$(jp $ns deploy/front '{.spec.template.spec.topologySpreadConstraints[0].maxSkew}')" 1 || return 1
  igual "$(jp $ns deploy/front '{.spec.template.spec.topologySpreadConstraints[0].whenUnsatisfiable}')" DoNotSchedule || return 1
  a="$(nos_de app=front | sort | uniq -c | sort -n | head -1 | awk '{print $1}')"
  b="$(nos_de app=front | sort | uniq -c | sort -n | tail -1 | awk '{print $1}')"
  [ "$(nos_de app=front | sort -u | wc -l | tr -d ' ')" -ge 2 ] && [ $((b - a)) -le 1 ]
}
checa equilibrado "O Deployment front (label app=front) precisa de 4 réplicas prontas, com topologySpreadConstraints (maxSkew 1, DoNotSchedule) e diferença de no máximo 1 pod entre os nós usados." equilibrado

fim "Afinidade aproxima, anti-afinidade afasta, e o spread equilibra."
