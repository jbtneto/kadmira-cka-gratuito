#!/usr/bin/env bash
# Solução comentada do lab 23.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=turno

# 1) O drain faz cordon e depois pede a remoção (eviction) de cada pod.
#    Só com --ignore-daemonsets ele para: há um pod com emptyDir (os dados somem) e um pod sem controlador
#    (ninguém vai recriá-lo). As duas flags abaixo dizem "eu sei, pode remover".
kubectl drain "$W1" --ignore-daemonsets --delete-emptydir-data --force --timeout=180s

# O PDB (minAvailable 3 de 4) fez o drain tirar um pod do caixa por vez. O avulso foi apagado e não volta.
kubectl -n $ns get pods -o wide

# 2) Fim da manutenção: uncordon. O nó volta a receber pods novos; os que saíram não voltam sozinhos.
kubectl uncordon "$W1"
kubectl label node "$W1" manutencao=feita

# 3) Conferir a aplicação (o rascunho, preso ao nó por nodeSelector, estava Pending e agora volta).
kubectl -n $ns rollout status deploy/caixa --timeout=180s

# 4) Com 4 prontos e mínimo de 3, uma interrupção é permitida.
kubectl -n $ns get pdb caixa-pdb -o jsonpath='{.status.disruptionsAllowed}' > "$home/23/interrupcoes.txt"
cat "$home/23/interrupcoes.txt"; echo
