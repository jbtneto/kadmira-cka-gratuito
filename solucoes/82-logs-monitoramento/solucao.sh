#!/usr/bin/env bash
# Solução comentada do lab 82.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=observa
d="$home/82"

# 1) top depende do metrics-server. --sort-by ordena do maior para o menor; a primeira coluna é o nome.
kubectl -n $ns top pods -l app=carga --sort-by=cpu --no-headers | head -1 | awk '{print $1}' > "$d/mais-cpu.txt"

# 2) Pod com mais de um container: sem -c o kubectl escolhe um (ou reclama). Diga qual.
kubectl -n $ns logs duplo -c auditoria | grep ERRO > "$d/erros.txt"

# 3) O container atual acabou de nascer. O motivo da queda está no log do container ANTERIOR.
#    Se o comando cair bem na hora em que o container está sendo recriado, a saída pode vir vazia: repita.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  kubectl -n $ns logs caiu --previous > "$d/motivo.txt" 2>/dev/null && grep -q motivo "$d/motivo.txt" && break
  sleep 3
done

# 4) Eventos filtrados por tipo. Eles somem depois de uma hora: olhe cedo.
kubectl -n $ns get events --field-selector type=Warning --sort-by=.lastTimestamp > "$d/avisos.txt"
cat "$d"/*.txt | sed -n 1,20p
