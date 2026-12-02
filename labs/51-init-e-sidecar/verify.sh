#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=esteira

init() {
  igual "$(jp $ns pod/site '{.status.phase}')" Running && [ -n "$(jp $ns pod/site '{.spec.initContainers[0].name}')" ] &&
    jp $ns pod/site '{.spec.containers[*].image}' | grep -q nginx &&
    curl_no "http://$(jp $ns pod/site '{.status.podIP}')/" | grep -qi pronto
}
checa init "O pod site precisa de um init container que grave a página, e o nginx precisa responder com a palavra 'pronto'." init

sidecar() {
  igual "$(jp $ns deploy/app '{.status.readyReplicas}')" 1 && igual "$(jp $ns deploy/app '{.status.updatedReplicas}')" 1 &&
    jp $ns deploy/app '{.spec.template.spec.containers[*].name}' | grep -qw leitor &&
    jp $ns deploy/app '{.spec.template.spec.containers[*].name}' | grep -qw app &&
    kubectl -n $ns logs deploy/app -c leitor --tail=5 2>/dev/null | grep -q 'evento'
}
checa sidecar "O Deployment app precisa manter o container app, ganhar o container leitor, e 'kubectl logs -c leitor' precisa mostrar as linhas 'evento ...'." sidecar

checa destravar "O pod espera-banco precisa estar Running (o init container termina quando o nome banco resolve no namespace)." \
  igual "$(jp $ns pod/espera-banco '{.status.phase}')" Running

fim "Init container prepara e sai; sidecar acompanha o container principal até o fim."
