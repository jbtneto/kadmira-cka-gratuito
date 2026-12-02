#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=restrito
ex() { kubectl -n $ns exec "$1" -- sh -c "$2" 2>/dev/null; }
usuario() {
  igual "$(ex sem-root 'id -u; id -g' | tr '\n' ' ')" "1000 3000 " &&
    ex sem-root 'id -G' | tr ' ' '\n' | grep -qx 2000 &&
    igual "$(ex sem-root 'stat -c %g /dados')" 2000
}
checa usuario "No pod sem-root, id precisa mostrar uid 1000, gid 3000 e o grupo 2000, e a pasta /dados (emptyDir) precisa pertencer ao grupo 2000." usuario
leitura() { ! ex imutavel 'touch /teste' && ex imutavel 'touch /tmp/teste' && igual "$(jp $ns pod/imutavel '{.spec.containers[0].securityContext.readOnlyRootFilesystem}')" true; }
checa somente-leitura "No pod imutavel, escrever em / precisa falhar e escrever em /tmp precisa funcionar." leitura
caps() {
  igual "$(jp $ns pod/rede '{.spec.containers[0].securityContext.capabilities.add}')" '["NET_ADMIN"]' &&
    igual "$(jp $ns pod/rede '{.spec.containers[0].securityContext.capabilities.drop}')" '["ALL"]' &&
    igual "$(jp $ns pod/rede '{.spec.containers[0].securityContext.allowPrivilegeEscalation}')" false &&
    igual "$(jp $ns pod/rede '{.status.phase}')" Running
}
checa capabilities "O container do pod rede precisa ter capabilities drop [ALL] e add [NET_ADMIN], allowPrivilegeEscalation: false, e estar Running." caps
fim "Três restrições, três lugares: pod, container e volume."
