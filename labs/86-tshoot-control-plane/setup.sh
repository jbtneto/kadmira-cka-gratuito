#!/usr/bin/env bash
# Scheduler com o caminho do kubeconfig errado; controller-manager com uma tag de imagem que não existe.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
MAN=/etc/kubernetes/manifests
BKP=/opt/cka-backup-27
limpar() {
  if no "$CP" test -d "$BKP"; then
    no "$CP" sh -c "cp $BKP/kube-scheduler.yaml $BKP/kube-controller-manager.yaml $MAN/ && rm -rf $BKP"
    sleep 15
  fi
  espera 180 sh -c "kubectl -n kube-system get pods --no-headers | grep -E 'kube-(scheduler|controller-manager)' | grep -c '1/1' | grep -qx 2"
  limpa_ns comando
}
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace comando
kubectl -n comando create deployment escala --image="$IMG_BUSYBOX" --replicas=1 -- sleep 360000
kubectl -n comando rollout status deploy/escala --timeout=120s
no "$CP" sh -c "mkdir -p $BKP && cp $MAN/kube-scheduler.yaml $MAN/kube-controller-manager.yaml $BKP/
  sed -i 's#--kubeconfig=\(.*\)/scheduler\.conf#--kubeconfig=\1/scheduler-novo.conf#' $MAN/kube-scheduler.yaml
  sed -i 's#\(image: .*kube-controller-manager\):.*#\1:v1.0.0-inexistente#' $MAN/kube-controller-manager.yaml"
# Espera os dois componentes saírem do ar e só então cria o que depende deles.
espera 120 sh -c "! kubectl -n kube-system get pods --no-headers | grep -E 'kube-(scheduler|controller-manager)' | grep -q '1/1'"
kubectl -n comando run agendado --image="$IMG_BUSYBOX" --command -- sleep 360000
kubectl -n comando scale deploy escala --replicas=3
sleep 5
