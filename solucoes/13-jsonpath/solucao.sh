#!/usr/bin/env bash
# Solução comentada do lab 13.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=inventario
d="$home/13"

# 1) Dois níveis de lista (pods e containers): dois range. sort -u tira as repetições.
kubectl -n $ns get pods -o jsonpath='{range .items[*]}{range .spec.containers[*]}{.image}{"\n"}{end}{end}' | sort -u > "$d/imagens.txt"

# 2) custom-columns monta a tabela; --no-headers tira o cabeçalho.
kubectl -n $ns get pods --no-headers -o custom-columns=POD:.metadata.name,NO:.spec.nodeName > "$d/pods-por-no.txt"

# 3) --sort-by ordena do menor para o maior: o mais antigo é o primeiro.
kubectl -n $ns get pods --sort-by=.metadata.creationTimestamp --no-headers -o custom-columns=:.metadata.name | head -1 > "$d/mais-antigo.txt"

# 4) Filtro dentro do jsonpath: ?(@.campo=="valor") escolhe itens de uma lista.
kubectl get nodes -o jsonpath='{range .items[*]}{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}{end}' > "$d/ips-nos.txt"

# 5) field-selector filtra no servidor por alguns campos (status.phase, metadata.name, spec.nodeName...).
kubectl -n $ns get pods --field-selector=status.phase!=Running --no-headers -o custom-columns=:.metadata.name > "$d/nao-rodando.txt"
head "$d"/*.txt
