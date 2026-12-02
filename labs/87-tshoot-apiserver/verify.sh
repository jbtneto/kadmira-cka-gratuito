#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

checa api "A API ainda não responde (kubectl get --raw=/readyz). O kube-apiserver precisa subir e ficar de pé." \
  kubectl --request-timeout=5s get --raw=/readyz

checa funcional "O Deployment prova (namespace socorro) precisa das 2 réplicas prontas." \
  igual "$(kubectl --request-timeout=5s -n socorro get deploy prova -o jsonpath='{.status.readyReplicas}' 2>/dev/null)" 2

fim "API de volta, e você consertou sem o kubectl: só com o que existe dentro do nó."
