#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=depura
efemero() {
  igual "$(jp $ns pod/minimo '{.spec.ephemeralContainers[?(@.name=="investigador")].targetContainerName}')" app
}
checa efemero "O pod minimo precisa ter um container efêmero chamado investigador com --target=app." efemero
checa processo "~/cka/83/processo.txt precisa conter o comando do processo 1 do container app (dica: é o binário da imagem pause)." grep -q "pause" "$home/83/processo.txt"
copia() {
  igual "$(jp $ns pod/quebrado-debug '{.status.phase}')" Running &&
    igual "$(jp $ns pod/quebrado-debug '{.spec.containers[?(@.name=="app")].image}')" "$IMG_BUSYBOX" &&
    kubectl -n $ns get pod quebrado >/dev/null 2>&1
}
checa copia "Esperava o pod quebrado-debug Running, com o container app da mesma imagem, e o pod quebrado original ainda existindo." copia
fim "Dois jeitos de olhar dentro de um pod que não coopera."
