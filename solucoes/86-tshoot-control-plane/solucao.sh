#!/usr/bin/env bash
# Solução comentada do lab 86.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
MAN=/etc/kubernetes/manifests

# Visão geral: quais componentes não estão 1/1 Running?
kubectl -n kube-system get pods | grep -E 'scheduler|controller-manager' || true

# 1) Scheduler em CrashLoopBackOff. O log diz que não achou .../scheduler-novo.conf.
kubectl -n kube-system logs "kube-scheduler-$CP" --tail=3 || true
no "$CP" sh -c 'ls /etc/kubernetes/*.conf'
#    O arquivo que existe é scheduler.conf. Corrige o argumento no manifesto.
no "$CP" sed -i 's#scheduler-novo\.conf#scheduler.conf#' $MAN/kube-scheduler.yaml

# 2) Controller-manager em ErrImagePull/ImagePullBackOff: a tag não existe.
#    A versão certa é a mesma dos outros componentes: copie a do kube-apiserver.
tag="$(no "$CP" sed -n 's#.*image: .*kube-apiserver:\(.*\)#\1#p' $MAN/kube-apiserver.yaml)"
no "$CP" sed -i "s#\(image: .*kube-controller-manager\):.*#\1:$tag#" $MAN/kube-controller-manager.yaml

# 3) O kubelet recria os static pods. Depois, scheduler agenda o pod e o controller cria as réplicas.
espera 180 sh -c "kubectl -n kube-system get pods --no-headers | grep -E 'kube-(scheduler|controller-manager)' | grep -c '1/1' | grep -qx 2"
kubectl -n comando wait --for=condition=Ready pod/agendado --timeout=180s
kubectl -n comando rollout status deploy/escala --timeout=180s
