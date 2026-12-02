#!/usr/bin/env bash
# Solução comentada do lab 24. Na prova, os comandos de dentro do nó são rodados depois de um ssh.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
M=/etc/kubernetes/manifests/etcd.yaml

# 1) Backup. Nada de decorar caminho: o manifesto do etcd diz onde estão a CA, o certificado e a chave.
no "$CP" sh -c "
  flag() { grep -- \"--\$1=\" $M | head -1 | cut -d= -f2; }
  ETCDCTL_API=3 etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert=\$(flag trusted-ca-file) --cert=\$(flag cert-file) --key=\$(flag key-file) \
    snapshot save /opt/backup/etcd-snapshot.db
  etcdutl snapshot status /opt/backup/etcd-snapshot.db -w table"

# 2) O acidente do enunciado.
kubectl -n loja create configmap depois-do-backup --from-literal=x=1
kubectl -n loja delete deployment vitrine
kubectl -n loja delete configmap pedidos

# 3) Restaurar em um diretório NOVO. O restore não mexe no etcd que está rodando.
no "$CP" etcdutl snapshot restore /opt/backup/etcd-snapshot.db --data-dir /var/lib/etcd-restore

# 4) Apontar o etcd para o diretório novo: basta trocar o hostPath do volume de dados.
#    O mountPath e o --data-dir ficam como estão (são o caminho visto de dentro do container).
#    O kubelet nota a mudança no arquivo e recria o pod do etcd.
no "$CP" sh -c "
  antigo=\$(grep -- '--data-dir=' $M | cut -d= -f2)
  sed -i \"s#path: \$antigo\\\$#path: /var/lib/etcd-restore#\" $M
  grep -n 'path:' $M"

# 5) Reiniciar o kube-apiserver (e, por garantia, controller-manager, scheduler e kubelet).
#    Sem isso o apiserver continua respondendo com o cache que tinha na memória: você restaura, lista os
#    recursos e parece que nada mudou. Parar o container basta: o kubelet sobe outro, porque é static pod.
sleep 20
no "$CP" sh -c 'for c in kube-apiserver kube-controller-manager kube-scheduler; do crictl stop $(crictl ps --name $c -q); done
  systemctl restart kubelet'

# 6) Esperar a API voltar com o estado do snapshot.
espera 300 kubectl --request-timeout=5s -n loja get configmap pedidos

# 7) Reiniciar o kubelet dos workers. O cluster "voltou no tempo": os kubelets ainda lembram de pods que a API
#    não conhece mais, e sem o restart aparecem pods presos em Terminating.
no "$W1" systemctl restart kubelet
no "$W2" systemctl restart kubelet
kubectl -n loja rollout status deploy/vitrine --timeout=180s
espera 120 kubectl --request-timeout=5s get --raw=/readyz
kubectl -n loja rollout status deploy/vitrine --timeout=180s
