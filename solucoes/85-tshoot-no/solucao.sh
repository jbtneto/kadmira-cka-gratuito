#!/usr/bin/env bash
# Solução comentada do lab 85. Na prova: ssh no nó, sudo -i, e os mesmos comandos.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

# 1) NotReady quase sempre é o kubelet. Primeiro o estado do serviço...
no "$W1" systemctl is-active kubelet || true      # inactive
no "$W1" systemctl is-enabled kubelet || true     # disabled
#    ...ligar e habilitar...
no "$W1" systemctl enable --now kubelet
sleep 8
#    ...e ver se ficou de pé. Não ficou: o journal mostra "unable to load client CA file ...ca-antigo.crt".
no "$W1" sh -c 'journalctl -u kubelet --no-pager | grep -i "client ca\|failed" | tail -3' || true
no "$W1" grep -n clientCAFile /var/lib/kubelet/config.yaml
#    O arquivo certo é o ca.crt que existe na mesma pasta. Corrige e reinicia.
no "$W1" sh -c "sed -i 's#-antigo\.crt#.crt#' /var/lib/kubelet/config.yaml && systemctl restart kubelet"

# 2) SchedulingDisabled = cordon. O uncordon desfaz.
kubectl uncordon "$W2"

# 3) Esperar o nó e o Deployment.
espera 300 sh -c "kubectl get node $W1 --no-headers | grep -qw Ready"
kubectl -n plantao rollout status deploy/ronda --timeout=300s
kubectl get nodes
