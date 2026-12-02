#!/usr/bin/env bash
# Corrige o mock exam g2b e calcula a nota (soma dos pesos das tarefas certas). Corte: 66%.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -uo pipefail
P=g2b
. "$(dirname "$0")/../../ambiente/lib.sh"
. "$(dirname "$0")/../comum.sh"

t01() {
local a="$(jp g2b-portal-gw gateway/portal-gw '{.status.conditions[?(@.type=="Programmed")].status}')" r="$(jp g2b-portal-gw httproute/portal-rota '{.status.parents[0].conditions[?(@.type=="Accepted")].status}')"
igual "$(jp g2b-portal-gw gateway/portal-gw '{.spec.gatewayClassName}')" traefik && igual "$a" True && igual "$r" True &&
  igual "$(jp g2b-portal-gw httproute/portal-rota '{.spec.parentRefs[0].name}')" portal-gw && igual "$(entrada portal.g2b.exemplo.local /)" portal
}
t02() {
grep -q "entrada-7731.csv ausente" "$D/motivo.txt" && igual "$(m_txt "$D/codigo.txt")" 3 && [ "$(jp g2b-lote pod/importador '{.status.containerStatuses[0].restartCount}')" -ge 1 ]
}
t03() {
[ -s "$D/nos.txt" ] || return 1
kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name} {.status.addresses[?(@.type=="InternalIP")].address}{"\n"}{end}' | while read -r n ip; do
  grep -E "^$n[[:space:]]+$ip[[:space:]]*$" "$D/nos.txt" >/dev/null || exit 1
done
}
t04() {
igual "$(m_tpl g2b-calculo calculo '.containers[0].resources.requests.cpu')" 100m && igual "$(jp g2b-calculo hpa/calculo '{.spec.scaleTargetRef.name}')" calculo &&
  igual "$(jp g2b-calculo hpa/calculo '{.spec.minReplicas}')" 2 && igual "$(jp g2b-calculo hpa/calculo '{.spec.maxReplicas}')" 5 &&
  igual "$(jp g2b-calculo hpa/calculo '{.spec.metrics[0].resource.target.averageUtilization}')" 60
}
t05() {
grep -q "$(m_ip g2b-painel-dns painel)" "$D/dns.txt" && grep -q 'painel.g2b-painel-dns.svc.cluster.local' "$D/dns.txt" 
}
t06() {
igual "$(jp g2b-cache-mem pod/cache '{.spec.volumes[0].emptyDir.medium}')" Memory && igual "$(jp g2b-cache-mem pod/cache '{.spec.volumes[0].emptyDir.sizeLimit}')" 64Mi &&
  kubectl -n g2b-cache-mem exec cache -- sh -c 'mount | grep " /cache " | grep -q tmpfs'
}
t07() {
m_prontas g2b-prod prod-api 3 && kubectl -n g2b-prod get svc prod-api && igual "$(m_tpl g2b-prod prod-api '.containers[0].image')" nginx:1.28-alpine &&
  [ -f "$D/kustomize/overlays/prod/kustomization.yaml" ] && grep -q "replicas: 1" "$D/kustomize/base/deployment.yaml" && ! grep -q "1.28" "$D/kustomize/base/deployment.yaml"
}
t08() {
igual "$(m_le g2b-nomes cliente http://web)" web && kubectl -n g2b-nomes exec cliente -- nslookup web.g2b-nomes.svc.cluster.local &&
  [ "$(jp kube-system deploy/coredns '{.status.readyReplicas}')" -ge 1 ]
}

tarefa t01 13 "Esperava o Gateway portal-gw (classe traefik, Programmed) e a HTTPRoute portal-rota ligada a ele e aceita, com portal.g2b.exemplo.local respondendo pela aplicação portal." t01
tarefa t02 12 "motivo.txt precisa ter a linha de erro do log do container (execução anterior) e codigo.txt o código de saída (Exit Code do Last State)." t02
tarefa t03 13 "nos.txt precisa ter uma linha por nó, com o nome e o InternalIP." t03
tarefa t04 15 "O container do Deployment calculo precisa de requests.cpu 100m, e o HPA calculo precisa apontar para ele com min 2, max 5 e alvo de 60% de CPU." t04
tarefa t05 13 "dns.txt precisa ter a saída do nslookup de painel.g2b-painel-dns.svc.cluster.local, com o ClusterIP do Service." t05
tarefa t06 10 "O pod cache precisa de um emptyDir com medium Memory e sizeLimit 64Mi, montado em /cache (um tmpfs)." t06
tarefa t07 12 "Esperava em g2b-prod o Deployment prod-api (pronto, com o que o overlay pede) e o Service prod-api, com a base sem alterações." t07
tarefa t08 12 "O pod cliente (namespace g2b-nomes) precisa resolver o nome web e receber 'web' em http://web, com o CoreDNS de pé." t08
resultado 66 60
