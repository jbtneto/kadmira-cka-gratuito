#!/usr/bin/env bash
# Solução comentada do lab 19.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

# 3) Primeiro descubra onde o kubelet procura: não presuma /etc/kubernetes/manifests, confira.
#    (na prova: ssh no nó e grep no arquivo de configuração do kubelet)
no "$W1" sed -n 's/^staticPodPath: *//p' /var/lib/kubelet/config.yaml > "$home/19/static-path.txt"
dir="$(cat "$home/19/static-path.txt")"

# 1) Gere o YAML com dry-run e grave o arquivo dentro do nó. O kubelet percebe sozinho, sem restart.
kubectl run vigia --image=busybox:1.37 --dry-run=client -o yaml --command -- sleep 3600 |
  no "$W1" sh -c "cat > $dir/vigia.yaml"

# 2) Apagar o pod pela API não adianta: é só um espelho. Remova o arquivo no nó.
no "$W2" rm -f "$dir/intruso.yaml"

espera 90 sh -c "kubectl get pod vigia-$W1 -o jsonpath='{.status.phase}' | grep -q Running"
espera 90 sh -c "! kubectl get pod intruso-$W2"
