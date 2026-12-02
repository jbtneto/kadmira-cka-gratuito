#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=tamanho
mesmo() { igual "$(jp $ns pod/$1 '{.metadata.uid}')" "$(jp $ns cm/origem "{.data.$1}")"; }
cpu() {
  mesmo api && igual "$(jp $ns pod/api '{.status.containerStatuses[0].restartCount}')" 0 &&
    igual "$(jp $ns pod/api '{.status.containerStatuses[0].resources.requests.cpu}')" 200m &&
    igual "$(jp $ns pod/api '{.status.containerStatuses[0].resources.limits.cpu}')" 400m
}
checa cpu "O pod api precisa ser o MESMO pod (não recriado), sem reinício, com 200m/400m de CPU já aplicados (status.containerStatuses[].resources)." cpu
memoria() {
  mesmo cache && igual "$(jp $ns pod/cache '{.status.containerStatuses[0].resources.limits.memory}')" 128Mi &&
    [ "$(jp $ns pod/cache '{.status.containerStatuses[0].restartCount}')" -ge 1 ] && igual "$(jp $ns pod/cache '{.status.phase}')" Running
}
checa memoria "O pod cache precisa ser o mesmo pod, com limite de memória de 128Mi aplicado e pelo menos um reinício do container (é o que a resizePolicy dele manda)." memoria
fim "Recursos alterados com os pods no ar."
