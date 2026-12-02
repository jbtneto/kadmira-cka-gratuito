#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=cofre
sc() { kubectl get sc "$1" -o jsonpath="$2" 2>/dev/null; }
antiga="$(cat "$HOME/.kube/cka-sc-padrao" 2>/dev/null)"
eh_padrao='{.metadata.annotations.storageclass\.kubernetes\.io/is-default-class}'

classe() {
  igual "$(sc rapido '{.provisioner}')" "$(sc "$antiga" '{.provisioner}')" && igual "$(sc rapido '{.reclaimPolicy}')" Retain &&
    igual "$(sc rapido '{.volumeBindingMode}')" WaitForFirstConsumer && igual "$(sc rapido '{.allowVolumeExpansion}')" true
}
checa classe "A StorageClass rapido precisa usar o provisionador da classe $antiga, com reclaimPolicy Retain, volumeBindingMode WaitForFirstConsumer e allowVolumeExpansion true." classe

padrao() { igual "$(sc rapido "$eh_padrao")" true && ! igual "$(sc "$antiga" "$eh_padrao")" true; }
checa padrao "rapido precisa ser a classe padrão e $antiga precisa deixar de ser (duas classes padrão é um erro comum)." padrao

dinamico() {
  igual "$(jp $ns pvc/cofre-dados '{.status.phase}')" Bound && igual "$(jp $ns pvc/cofre-dados '{.spec.storageClassName}')" rapido &&
    igual "$(jp $ns pvc/cofre-dados '{.spec.resources.requests.storage}')" 200Mi &&
    igual "$(jp $ns pod/cofre '{.status.phase}')" Running &&
    jp $ns pod/cofre '{.spec.volumes[*].persistentVolumeClaim.claimName}' | grep -qw cofre-dados
}
checa dinamico "O PVC cofre-dados (200Mi) precisa estar Bound pela classe rapido e ser usado pelo pod cofre (Running)." dinamico

retain() {
  local v
  v="$(jp $ns pvc/cofre-dados '{.spec.volumeName}')"
  [ -n "$v" ] && igual "$(tr -d '[:space:]' < "$home/79/pv.txt")" "$v" &&
    igual "$(kubectl get pv "$v" -o jsonpath='{.spec.persistentVolumeReclaimPolicy}')" Retain
}
checa retain "O arquivo ~/cka/79/pv.txt precisa ter o nome do PV ligado ao cofre-dados, e esse PV precisa ter política Retain." retain

fim "Ninguém criou PV: a StorageClass criou. É assim que storage funciona em quase todo cluster de verdade."
