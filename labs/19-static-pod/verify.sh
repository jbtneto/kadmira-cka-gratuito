#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

vigia_ok() {
  igual "$(jp default "pod/vigia-$W1" '{.status.phase}')" Running &&
    igual "$(jp default "pod/vigia-$W1" '{.metadata.ownerReferences[0].kind}')" Node
}
checa vigia "Não achei o static pod vigia-$W1 em Running. O manifesto precisa estar na pasta de static pods do nó $W1, com metadata.name vigia." vigia_ok

sem_intruso() {
  ! kubectl get pod "intruso-$W2" >/dev/null 2>&1 && ! no "$W2" test -e /etc/kubernetes/manifests/intruso.yaml
}
checa intruso "O pod intruso-$W2 ainda existe (ou o manifesto dele continua no nó). Apague o arquivo no nó $W2." sem_intruso

caminho_ok() {
  igual "$(tr -d '[:space:]' < "$home/19/static-path.txt")" "$(no "$W1" sed -n 's/^staticPodPath: *//p' /var/lib/kubelet/config.yaml | tr -d '[:space:]')"
}
checa caminho "O arquivo ~/cka/19/static-path.txt precisa conter só o valor de staticPodPath do kubelet." caminho_ok

fim "Certo. Static pod é arquivo no disco do nó: quem manda é o kubelet, não a API."
