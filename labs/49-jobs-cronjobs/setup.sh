#!/usr/bin/env bash
# Um Job que falha sempre: o comando lê um arquivo que não existe.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns lote; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace lote
cat <<YAML | kubectl -n lote apply -f -
apiVersion: batch/v1
kind: Job
metadata: { name: importacao }
spec:
  backoffLimit: 1
  template:
    spec:
      restartPolicy: Never
      containers:
        - name: importacao
          image: $IMG_BUSYBOX
          command: ["sh", "-c", "echo lendo /dados/entrada.csv; cat /dados/entrada.csv && echo importado"]
YAML
espera 120 sh -c "kubectl -n lote get job importacao -o jsonpath='{.status.conditions[?(@.type==\"Failed\")].status}' | grep -q True"
