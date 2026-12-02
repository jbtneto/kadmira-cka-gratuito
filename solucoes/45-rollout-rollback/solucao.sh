#!/usr/bin/env bash
# Solução comentada do lab 45.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=entregas

# 1) Ver o que aconteceu e desfazer. Sem --to-revision, o undo volta para a revisão anterior.
kubectl -n $ns rollout history deploy/painel
kubectl -n $ns rollout undo deploy/painel
kubectl -n $ns rollout status deploy/painel --timeout=180s

# 2) Estratégia: mudar strategy NÃO cria revisão nova (só mudanças em spec.template criam).
kubectl -n $ns patch deploy painel -p '{"spec":{"strategy":{"type":"RollingUpdate","rollingUpdate":{"maxSurge":1,"maxUnavailable":0}}}}'

# 3) Nova versão: qualquer mudança no template do pod dispara um rollout.
kubectl -n $ns set env deploy/painel VERSAO=2
kubectl -n $ns annotate deploy painel kubernetes.io/change-cause="VERSAO=2" --overwrite
kubectl -n $ns rollout status deploy/painel --timeout=240s

# 4) Histórico.
kubectl -n $ns rollout history deploy/painel > "$home/45/historico.txt"
cat "$home/45/historico.txt"
