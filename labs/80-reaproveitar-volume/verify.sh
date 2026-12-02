#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=arquivo
pv() { kubectl get pv "$1" -o jsonpath="$2" 2>/dev/null; }
reaproveitar() {
  igual "$(pv pv-relatorios '{.metadata.uid}')" "$(jp $ns cm/origem '{.data.uid}')" &&
    igual "$(pv pv-relatorios '{.status.phase}')" Bound && igual "$(pv pv-relatorios '{.spec.claimRef.name}')" relatorios-novo &&
    igual "$(jp $ns pvc/relatorios-novo '{.status.phase}')" Bound
}
checa reaproveitar "O PV pv-relatorios precisa ser o mesmo objeto do início (não recriado), em Bound, ligado ao PVC relatorios-novo." reaproveitar
dados() {
  igual "$(jp $ns pod/leitor '{.spec.volumes[?(@.persistentVolumeClaim.claimName=="relatorios-novo")].name}' | wc -w | tr -d ' ')" 1 &&
    igual "$(kubectl -n $ns exec leitor -- cat /dados/relatorio.txt 2>/dev/null)" fechamento-2026
}
checa dados "O pod leitor precisa montar o PVC relatorios-novo em /dados e ler o relatorio.txt original (conteúdo fechamento-2026)." dados
checa politica "O PV pv-temp precisa ter persistentVolumeReclaimPolicy Delete." igual "$(pv pv-temp '{.spec.persistentVolumeReclaimPolicy}')" Delete
fim "Volume recuperado com os dados, sem recriar nada."
