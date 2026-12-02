#!/usr/bin/env bash
# Um pod "banco" preso ao segundo worker; o resto é criado pelo aluno.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns espalha; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace espalha
kubectl -n espalha run banco --image="$IMG_BUSYBOX" --labels=app=banco --overrides="{\"spec\":{\"nodeName\":\"$W2\",\"terminationGracePeriodSeconds\":2}}" --command -- sleep 360000
kubectl -n espalha wait --for=condition=Ready pod/banco --timeout=120s
