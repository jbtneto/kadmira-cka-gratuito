#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=arquivo
pv() { kubectl get pv "$1" -o jsonpath="$2" 2>/dev/null; }

pv_ok() {
  igual "$(pv pv-relatorios '{.spec.capacity.storage}')" 1Gi && igual "$(pv pv-relatorios '{.spec.accessModes[0]}')" ReadWriteOnce &&
    igual "$(pv pv-relatorios '{.spec.storageClassName}')" manual &&
    igual "$(pv pv-relatorios '{.spec.persistentVolumeReclaimPolicy}')" Retain &&
    igual "$(pv pv-relatorios '{.spec.hostPath.path}')" /mnt/dados/relatorios
}
checa pv "O PV pv-relatorios precisa ter 1Gi, ReadWriteOnce, storageClassName manual, política Retain e hostPath /mnt/dados/relatorios." pv_ok

pvc_ok() {
  igual "$(jp $ns pvc/pvc-relatorios '{.status.phase}')" Bound && igual "$(jp $ns pvc/pvc-relatorios '{.spec.volumeName}')" pv-relatorios &&
    igual "$(jp $ns pvc/pvc-relatorios '{.spec.resources.requests.storage}')" 500Mi
}
checa pvc "O PVC pvc-relatorios (500Mi) precisa estar Bound no pv-relatorios." pvc_ok

pod_ok() {
  igual "$(jp $ns pod/gerador '{.status.phase}')" Running &&
    jp $ns pod/gerador '{.spec.volumes[*].persistentVolumeClaim.claimName}' | grep -qw pvc-relatorios &&
    kubectl -n $ns exec gerador -- test -s /dados/relatorio.txt
}
checa pod "O pod gerador precisa estar Running, montar o pvc-relatorios em /dados e ter gravado /dados/relatorio.txt (com conteúdo)." pod_ok

antigo() {
  igual "$(jp $ns pvc/pvc-antigo '{.status.phase}')" Bound && igual "$(jp $ns pvc/pvc-antigo '{.spec.volumeName}')" pv-antigo
}
checa antigo "O PVC pvc-antigo precisa estar Bound no pv-antigo." antigo

fim "PV é a oferta, PVC é o pedido. Só casam quando classe, modo de acesso e tamanho combinam."
