#!/usr/bin/env bash
# Solução comentada do mock exam g2b. Ordem: primeiro o que conserta o cluster, por último o que reinicia o kube-apiserver.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -euo pipefail
P=g2b
. "$(dirname "$0")/../../../ambiente/lib.sh"
. "$(dirname "$0")/../../../simulados/comum.sh"


# ---------- T08 (12%) Os pods voltam a resolver nomes de Service
# Pelo IP a aplicação responde: rede de pods e Service estão bons. O que falha é o nome. O resolv.conf do pod
# aponta para o Service kube-dns: ele tem endpoints?
kubectl -n kube-system get deploy coredns; kubectl -n kube-system get endpointslices -l kubernetes.io/service-name=kube-dns
kubectl -n kube-system scale deploy coredns --replicas=2
kubectl -n kube-system rollout status deploy/coredns --timeout=180s
espera 90 sh -c "kubectl -n g2b-nomes exec cliente -- wget -q -T 3 -O- http://web | grep -qx web" 

# ---------- T01 (13%) Gateway portal-gw e HTTPRoute portal-rota entregando o host
# O Gateway é a porta de entrada (classe, porta, protocolo); a HTTPRoute é o roteamento. São objetos separados.
cat <<'YAML' | kubectl -n g2b-portal-gw apply -f -
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: { name: portal-gw }
spec:
  gatewayClassName: traefik
  listeners:
    - { name: http, protocol: HTTP, port: 80 }
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: { name: portal-rota }
spec:
  parentRefs: [{ name: portal-gw }]
  hostnames: ["portal.g2b.exemplo.local"]
  rules:
    - backendRefs: [{ name: portal, port: 80 }]
YAML
kubectl -n g2b-portal-gw wait --for=condition=Programmed gateway/portal-gw --timeout=120s
sleep 5; entrada portal.g2b.exemplo.local /

# ---------- T02 (12%) Arquivos motivo.txt e codigo.txt do container que morre
# --previous lê o log da execução que morreu. O código de saída fica no estado anterior do container.
# Entre uma queda e a seguinte o log anterior fica indisponível por um instante: repete até ele vir.
until kubectl -n g2b-lote logs importador --previous 2>/dev/null | grep -i falha > "$D/motivo.txt"; do sleep 2; done
kubectl -n g2b-lote get pod importador -o jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}' > "$D/codigo.txt"
cat "$D/motivo.txt" "$D/codigo.txt"; echo

# ---------- T03 (13%) Arquivo nos.txt com nome e IP interno de cada nó
# range percorre a lista; o filtro [?(@.type=="InternalIP")] escolhe o endereço certo dentro de cada nó.
kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name} {.status.addresses[?(@.type=="InternalIP")].address}{"\n"}{end}' > "$D/nos.txt"
cat "$D/nos.txt" 

# ---------- T04 (15%) HPA calculo com requests de CPU no Deployment
# Sem request o HPA não tem como calcular porcentagem: a conta é uso / request.
kubectl -n g2b-calculo set resources deploy/calculo --requests=cpu=100m
kubectl -n g2b-calculo autoscale deploy calculo --min=2 --max=5 --cpu-percent=60

# ---------- T05 (13%) Arquivo dns.txt com a consulta ao nome do Service
# A resolução que importa é a de dentro do cluster: o pod descartável faz a consulta e some.
kubectl -n g2b-painel-dns run dns-consulta --rm -i --restart=Never --quiet --image=busybox:1.37 -- nslookup painel.g2b-painel-dns.svc.cluster.local > "$D/dns.txt"
cat "$D/dns.txt" 

# ---------- T06 (10%) Pod cache com volume em memória
cat <<'YAML' | kubectl -n g2b-cache-mem apply -f -
apiVersion: v1
kind: Pod
metadata: { name: cache }
spec:
  containers:
    - name: cache
      image: busybox:1.37
      command: [sleep, "360000"]
      volumeMounts: [{ name: cache, mountPath: /cache }]
  volumes:
    - name: cache
      emptyDir: { medium: Memory, sizeLimit: 64Mi }     # tmpfs: conta na memória do pod e some com ele
YAML
kubectl -n g2b-cache-mem wait --for=condition=Ready pod/cache --timeout=120s

# ---------- T07 (12%) Overlay do Kustomize aplicado no namespace g2b-prod
o="$D/kustomize/overlays/prod"; mkdir -p "$o"
# Um arquivo só. O overlay aponta para a base e declara o que muda; a base fica como está.
cat > "$o/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base
namespace: g2b-prod
namePrefix: prod-
replicas:
  - { name: api, count: 3 }
images:
  - { name: nginx, newTag: 1.28-alpine }
YAML
# Sempre renderize antes de aplicar: erro de recuo aparece aqui.
kubectl kustomize "$o" | grep -E "name:|image:|replicas:"
kubectl apply -k "$o"
kubectl -n g2b-prod rollout status deploy/prod-api --timeout=180s

sleep 8
