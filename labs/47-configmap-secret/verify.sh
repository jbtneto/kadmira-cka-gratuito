#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=cadastro
no_pod() { kubectl -n $ns exec deploy/cadastro -- "$@" 2>/dev/null; }

objetos() {
  igual "$(jp $ns cm/app-config '{.data.APP_MODO}')" producao && igual "$(jp $ns cm/app-config '{.data.APP_COR}')" verde &&
    igual "$(jp $ns secret/db-credenciais '{.data.usuario}' | base64 -d 2>/dev/null)" app &&
    igual "$(jp $ns secret/db-credenciais '{.data.senha}' | base64 -d 2>/dev/null)" 'S3nh4-Forte'
}
checa objetos "Esperava o ConfigMap app-config (APP_MODO=producao, APP_COR=verde) e o Secret db-credenciais (usuario=app, senha=S3nh4-Forte)." objetos

variaveis() {
  igual "$(jp $ns deploy/cadastro '{.status.readyReplicas}')" 1 &&
    igual "$(no_pod printenv APP_MODO)" producao && igual "$(no_pod printenv APP_COR)" verde &&
    igual "$(no_pod printenv DB_SENHA)" 'S3nh4-Forte' &&
    igual "$(jp $ns deploy/cadastro '{.spec.template.spec.containers[0].env[?(@.name=="DB_SENHA")].valueFrom.secretKeyRef.name}')" db-credenciais
}
checa variaveis "Dentro do container, APP_MODO e APP_COR devem vir do ConfigMap e DB_SENHA da chave senha do Secret (secretKeyRef, não valor fixo)." variaveis

arquivos() { igual "$(no_pod cat /etc/app/APP_COR)" verde && igual "$(no_pod cat /etc/app/APP_MODO)" producao; }
checa arquivos "O ConfigMap app-config precisa estar montado como volume em /etc/app (um arquivo por chave)." arquivos

fila() {
  igual "$(jp $ns deploy/fila '{.status.readyReplicas}')" 1 &&
    igual "$(kubectl -n $ns exec deploy/fila -- printenv FILA_URL 2>/dev/null)" 'amqp://fila:5672'
}
checa fila "O Deployment fila precisa ficar Ready com FILA_URL=amqp://fila:5672 vindo do ConfigMap fila-config." fila

fim "Configuração separada da imagem: é isso que permite a mesma imagem rodar em qualquer ambiente."
