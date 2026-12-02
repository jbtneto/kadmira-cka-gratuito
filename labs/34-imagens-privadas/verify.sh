#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=privado
secret() {
  igual "$(jp $ns secret/registro-cred '{.type}')" kubernetes.io/dockerconfigjson &&
    jp $ns secret/registro-cred '{.data.\.dockerconfigjson}' | base64 -d 2>/dev/null |
      python3 -c 'import sys,json; a=json.load(sys.stdin)["auths"]["registro.exemplo.local"]; sys.exit(0 if a.get("username")=="robo" and a.get("password") else 1)'
}
checa secret "Esperava o Secret registro-cred do tipo kubernetes.io/dockerconfigjson, com o servidor registro.exemplo.local e o usuário robo." secret
deployment() {
  igual "$(jp $ns deploy/app '{.spec.template.spec.imagePullSecrets[0].name}')" registro-cred &&
    igual "$(jp $ns deploy/app '{.spec.template.spec.containers[0].image}')" registro.exemplo.local/time/app:1.0
}
checa deployment "O template do Deployment app precisa ter imagePullSecrets com registro-cred, sem trocar a imagem." deployment
conta() {
  igual "$(jp $ns sa/construtor '{.imagePullSecrets[0].name}')" registro-cred || return 1
  kubectl -n $ns delete pod prova-conta --ignore-not-found --wait=true >/dev/null 2>&1
  kubectl -n $ns run prova-conta --image=registro.exemplo.local/time/app:1.0 --overrides='{"spec":{"serviceAccountName":"construtor"}}' >/dev/null 2>&1
  local r; r="$(jp $ns pod/prova-conta '{.spec.imagePullSecrets[0].name}')"
  kubectl -n $ns delete pod prova-conta --wait=false >/dev/null 2>&1
  igual "$r" registro-cred
}
checa conta "A ServiceAccount construtor precisa ter imagePullSecrets com registro-cred (criei um pod de teste com ela e ele não recebeu a credencial)." conta
fim "Credencial criada e entregue de dois jeitos: no pod e na ServiceAccount. (O registro do lab não existe: a imagem continua sem baixar.)"
