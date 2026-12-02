#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=config
eco() {
  igual "$(jp $ns pod/eco '{.spec.containers[0].command}')" '["echo"]' &&
    igual "$(jp $ns pod/eco '{.spec.containers[0].env[?(@.name=="AMBIENTE")].value}')" producao &&
    kubectl -n $ns logs eco 2>/dev/null | grep -qx "ambiente: producao"
}
checa eco "O pod eco precisa ter command [echo], a variável AMBIENTE=producao, e o log tem que ser exatamente 'ambiente: producao'." eco
checa relogio "O Deployment relogio precisa ter 1 réplica pronta (o comando do container tem um erro)." igual "$(jp $ns deploy/relogio '{.status.readyReplicas}')" 1
infos() {
  igual "$(kubectl -n $ns exec infos -- printenv NO 2>/dev/null)" "$(jp $ns pod/infos '{.spec.nodeName}')" &&
    igual "$(kubectl -n $ns exec infos -- printenv MEU_IP 2>/dev/null)" "$(jp $ns pod/infos '{.status.podIP}')" &&
    igual "$(jp $ns pod/infos '{.spec.containers[0].env[?(@.name=="NO")].valueFrom.fieldRef.fieldPath}')" spec.nodeName
}
checa infos "No pod infos, NO precisa ser o nome do nó e MEU_IP o IP do pod, lidos com fieldRef (não escritos à mão)." infos
fim "Comando, argumentos e variáveis sob controle."
