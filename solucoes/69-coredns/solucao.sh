#!/usr/bin/env bash
# Solução comentada do lab 69.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
f="$home/69/Corefile"

# 1) O plugin kubernetes responde pela zona errada (cluster.interno). O domínio do cluster é cluster.local:
#    é o que está no /etc/resolv.conf dos pods e no kubelet (clusterDomain).
kubectl -n kube-system get cm coredns -o jsonpath='{.data.Corefile}' > "$f"
grep -n kubernetes "$f"
sed -i.bak 's/kubernetes cluster\.interno/kubernetes cluster.local/' "$f"

# 2) Nome estático com o plugin hosts. Só pode existir um bloco hosts: se já houver, acrescenta a linha nele;
#    se não, cria o bloco antes do forward, com fallthrough para os outros nomes seguirem adiante.
if grep -qE '^[[:space:]]*hosts[[:space:]]*\{' "$f"; then
  awk '{print} /^[[:space:]]*hosts[[:space:]]*\{/ {print "           10.10.10.10 legado.empresa.internal"}' "$f" > "$f.novo"
else
  awk '/^[[:space:]]*forward / {print "        hosts {\n           10.10.10.10 legado.empresa.internal\n           fallthrough\n        }"} {print}' "$f" > "$f.novo"
fi
mv "$f.novo" "$f"
cat "$f"
kubectl -n kube-system create configmap coredns --from-file=Corefile="$f" --dry-run=client -o yaml | kubectl apply -f -
rm -f "$f" "$f.bak"

# 3) Réplicas e aplicação imediata da configuração.
kubectl -n kube-system scale deploy coredns --replicas=3
kubectl -n kube-system rollout restart deploy coredns
kubectl -n kube-system rollout status deploy coredns --timeout=180s

# 4) Teste de dentro de um pod: é de lá que a resolução importa.
sleep 5
kubectl -n nomes run dns-solucao --rm -i --restart=Never --quiet --image=busybox:1.37 -- \
  nslookup painel.nomes.svc.cluster.local > "$home/69/painel.txt"
cat "$home/69/painel.txt"
