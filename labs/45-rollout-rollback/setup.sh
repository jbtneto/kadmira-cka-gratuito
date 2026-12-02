#!/usr/bin/env bash
# Publica o painel e, em seguida, uma atualização com uma tag de imagem que não existe: o rollout trava.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns entregas; rm -rf "$home/45"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/45"
kubectl create namespace entregas
kubectl -n entregas create deployment painel --image="$IMG_NGINX" --replicas=4
kubectl -n entregas annotate deploy painel kubernetes.io/change-cause="versao inicial"
kubectl -n entregas rollout status deploy/painel --timeout=180s
kubectl -n entregas set image deploy/painel nginx=nginx:1.99-nao-existe
kubectl -n entregas annotate deploy painel kubernetes.io/change-cause="atualiza para 1.99" --overwrite
# Espera o sintoma aparecer.
espera 90 sh -c "kubectl -n entregas get pods | grep -qE 'ImagePull|ErrImage'"
