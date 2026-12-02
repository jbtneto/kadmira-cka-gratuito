#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=monitor
sa="system:serviceaccount:$ns:coletor"
pode() { [ "$(kubectl auth can-i "$@" --as="$sa" 2>/dev/null)" = yes ]; }

conta() { kubectl -n $ns get sa coletor && igual "$(jp $ns pod/agente '{.spec.serviceAccountName}')" coletor && igual "$(jp $ns pod/agente '{.status.phase}')" Running; }
checa conta "Esperava a ServiceAccount coletor e o pod agente rodando com serviceAccountName: coletor." conta

permissao() { pode list nodes && pode get nodes && ! pode delete nodes && ! pode get secrets -n $ns && ! pode list pods -n kube-system; }
checa permissao "A coletor precisa poder list e get em nodes, e NÃO pode apagar nós, ler Secrets nem listar pods de kube-system (nada de cluster-admin ou view)." permissao

token() {
  python3 - "$home/33/token.txt" "$sa" <<'PY'
import sys, json, base64, time
t = open(sys.argv[1]).read().strip().split(".")
p = t[1] + "=" * (-len(t[1]) % 4)
d = json.loads(base64.urlsafe_b64decode(p))
sys.exit(0 if d.get("sub") == sys.argv[2] and d.get("exp", 0) > time.time() else 1)
PY
}
checa token "~/cka/33/token.txt precisa conter um token (JWT) da ServiceAccount coletor ainda dentro da validade." token

fim "Identidade própria, permissão mínima de cluster e token de curta duração."
