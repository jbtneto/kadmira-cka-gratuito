#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=homolog
d=deploy/api-hml
base_intacta() { grep -q "name: DEBUG" "$home/42/base/deployment.yaml" && ! grep -q "1.28" "$home/42/base/deployment.yaml"; }
transformers() {
  base_intacta && igual "$(jp $ns $d '{.metadata.annotations.time}')" plataforma &&
    igual "$(jp $ns svc/api-hml '{.metadata.annotations.time}')" plataforma &&
    igual "$(jp $ns $d '{.status.readyReplicas}')" 1
}
checa transformers "Esperava em homolog o Deployment api-hml (pronto) e o Service api-hml, os dois com a anotação time=plataforma, e a base sem alterações." transformers
checa imagem "O container api do Deployment api-hml precisa usar nginx:1.28-alpine." \
  igual "$(jp $ns $d '{.spec.template.spec.containers[?(@.name=="api")].image}')" nginx:1.28-alpine
json() {
  igual "$(jp $ns $d '{.spec.template.spec.containers[?(@.name=="api")].env[*].name}')" REGIAO
}
checa json "O container api precisa ficar só com a variável REGIAO: DEBUG tem que sair pelo overlay." json
mesclagem() {
  igual "$(jp $ns $d '{.spec.template.spec.containers[*].name}' | tr ' ' '\n' | sort | tr '\n' ' ')" "api log " &&
    igual "$(jp $ns $d '{.spec.template.spec.containers[?(@.name=="log")].image}')" "$IMG_BUSYBOX"
}
checa mesclagem "O Deployment precisa ter dois containers: api e log (busybox:1.37)." mesclagem
fim "Overlay completo: transformadores para o que é geral, patch para o que é específico."
