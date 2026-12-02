# Resolução do lab 92 — Simulado final — 13 tarefas em 90 minutos

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 92
- **Duração alvo**: 30 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/92-simulado/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 92`)

## Abertura (até 20 segundos)

"Resolução do lab 92. Uma prova completa no formato da CKA, com tarefas de todos os domínios, peso por tarefa e nota no final. A nota de corte é 66%."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 92`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. T01 (6%) RBAC — a ServiceAccount auditor lê tudo em prova, e só lá
2. T02 (7%) Deployment web com 3 réplicas, label tier=front e requests definidos
3. T03 (6%) Service web-np do tipo NodePort na porta 30090
4. T04 (6%) Pod fixo rodando no segundo worker
5. T05 (7%) ConfigMap parametros montado em /etc/parametros no pod leitor
6. T06 (8%) PV pv-prova e PVC pvc-prova ligados
7. T07 (9%) NetworkPolicy em prova-db — só pods acesso=banco do namespace prova chegam ao banco
8. T08 (8%) Deployment quebrado com as 2 réplicas prontas
9. T09 (6%) Arquivo ~/cka/92/erros.txt com as linhas de ERRO do pod registrador
10. T10 (8%) Static pod sentinela no nó do control plane
11. T11 (7%) HPA web — mínimo 3, máximo 5, 70% de CPU
12. T12 (10%) HTTPRoute prova-rota entrega prova.exemplo.local no Service web
13. T13 (12%) Snapshot do etcd em /opt/prova/etcd.db no nó do control plane

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"T01 — ClusterRole existente + RoleBinding: as permissões valem só no namespace do binding."

```bash
kubectl -n prova create serviceaccount auditor
kubectl -n prova create rolebinding auditor-view --clusterrole=view --serviceaccount=prova:auditor
```

### Passo 2

"T02 — três comandos imperativos."

```bash
kubectl -n prova create deployment web --image=nginx:1.27-alpine --replicas=3
kubectl -n prova set resources deploy/web --requests=cpu=50m,memory=32Mi
kubectl -n prova label deploy web tier=front
```

### Passo 3

"T03 — NodePort fixo precisa de YAML (ou de um patch depois do expose)."

```bash
kubectl -n prova expose deploy web --name=web-np --type=NodePort --port=80
kubectl -n prova patch svc web-np --type=json -p='[{"op":"replace","path":"/spec/ports/0/nodePort","value":30090}]'
```

### Passo 4

"T04 — nodeName fura o scheduler; nodeSelector por hostname também serviria."

```bash
kubectl -n prova run fixo --image=busybox:1.37 --overrides="{\"spec\":{\"nodeName\":\"cka-worker2\"}}" --command -- sleep 360000
```

> Este bloco saiu do script com aspas e barras de escape. Na gravação, digite os comandos
> equivalentes um a um, como no roteiro da aula 92.

### Passo 5

"T05 — ConfigMap como volume: uma chave vira um arquivo."

```bash
kubectl -n prova create configmap parametros --from-literal=LIMITE=10
cat <<'YAML' | kubectl -n prova apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: leitor
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: leitor
      image: busybox:1.37
      command: ["sleep", "360000"]
      volumeMounts:
        - { name: parametros, mountPath: /etc/parametros }
  volumes:
    - name: parametros
      configMap: { name: parametros }
YAML
```

### Passo 6

"T06 — PV e PVC com a mesma classe e modo de acesso."

```bash
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-prova
spec:
  capacity: { storage: 100Mi }
  accessModes: [ReadWriteOnce]
  storageClassName: prova
  hostPath: { path: /mnt/prova }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: pvc-prova
  namespace: prova
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: prova
  resources:
    requests: { storage: 50Mi }
YAML
```

### Passo 7

"T07 — a política fica no namespace do DESTINO (prova-db). Seleciona tudo e libera só a origem pedida."

```bash
cat <<'YAML' | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: so-prova
  namespace: prova-db
spec:
  podSelector: {}
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector:
            matchLabels: { kubernetes.io/metadata.name: prova }
          podSelector:
            matchLabels: { acesso: banco }
      ports:
        - { protocol: TCP, port: 80 }
YAML
```

### Passo 8

"T08 — dois defeitos: tag inexistente e request de 500Gi de memória (nenhum nó comporta)."

```bash
kubectl -n prova set image deploy/quebrado app=busybox:1.37
kubectl -n prova set resources deploy/quebrado --requests=memory=16Mi
```

### Passo 9

"T09 — log filtrado."

```bash
kubectl -n prova logs registrador | grep ERRO > ~/cka/92/erros.txt
```

### Passo 10

"T10 — static pod: arquivo na pasta de manifestos do nó do control plane."

```bash
kubectl run sentinela --image=busybox:1.37 --dry-run=client -o yaml --command -- sleep 360000 |
  # dentro do nó cka-control-plane:
  sh -c 'cat > /etc/kubernetes/manifests/sentinela.yaml'
```

### Passo 11

"T11 — HPA imperativo (o Deployment já tem request de CPU, da T02)."

```bash
cat <<'YAML' | kubectl -n prova apply -f -
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: web
spec:
  scaleTargetRef: { apiVersion: apps/v1, kind: Deployment, name: web }
  minReplicas: 3
  maxReplicas: 5
  metrics:
    - type: Resource
      resource: { name: cpu, target: { type: Utilization, averageUtilization: 70 } }
YAML
```

### Passo 12

"T12 — Service ClusterIP + HTTPRoute ligada ao Gateway que já existe."

```bash
kubectl -n prova expose deploy web --port=80
cat <<'YAML' | kubectl -n prova apply -f -
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: prova-rota
spec:
  parentRefs:
    - name: prova-gw
  hostnames: ["prova.exemplo.local"]
  rules:
    - backendRefs:
        - { name: web, port: 80 }
YAML
```

### Passo 13

"T13 — snapshot do etcd, com os caminhos lidos do manifesto."

```bash
# dentro do nó cka-control-plane:
sh -c '
  M=/etc/kubernetes/manifests/etcd.yaml
  flag() { grep -- "--$1=" $M | head -1 | cut -d= -f2; }
  ETCDCTL_API=3 etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert=$(flag trusted-ca-file) --cert=$(flag cert-file) --key=$(flag key-file) \
    snapshot save /opt/prova/etcd.db'
```

### Passo 14

"Espera tudo assentar antes de corrigir."

```bash
kubectl -n prova rollout status deploy/web --timeout=180s
kubectl -n prova rollout status deploy/quebrado --timeout=180s
kubectl -n prova wait --for=condition=Ready pod/fixo pod/leitor --timeout=180s
```

## Conferência

```bash
ambiente/cka verificar 92
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **T01 (6%) RBAC — a ServiceAccount auditor lê tudo em prova, e só lá** — RoleBinding (não ClusterRoleBinding) apontando para o ClusterRole view que já existe.
- **T02 (7%) Deployment web com 3 réplicas, label tier=front e requests definidos** — kubectl create deployment + kubectl set resources + kubectl label. O label pedido é no Deployment.
- **T03 (6%) Service web-np do tipo NodePort na porta 30090** — Gere com kubectl expose --type=NodePort --dry-run=client -o yaml e acrescente nodePort.
- **T04 (6%) Pod fixo rodando no segundo worker** — nodeName ou nodeSelector com kubernetes.io/hostname.
- **T05 (7%) ConfigMap parametros montado em /etc/parametros no pod leitor** — kubectl create configmap + volume do tipo configMap.
- **T06 (8%) PV pv-prova e PVC pvc-prova ligados** — Classe prova nos dois, ReadWriteOnce, PV 100Mi com hostPath /mnt/prova, PVC 50Mi.
- **T07 (9%) NetworkPolicy em prova-db — só pods acesso=banco do namespace prova chegam ao banco** — namespaceSelector (kubernetes.io/metadata.name: prova) e podSelector no mesmo item de from.
- **T08 (8%) Deployment quebrado com as 2 réplicas prontas** — Dois problemas: a tag da imagem e um request de memória impossível.
- **T09 (6%) Arquivo ~/cka/92/erros.txt com as linhas de ERRO do pod registrador** — kubectl -n prova logs registrador | grep ERRO
- **T10 (8%) Static pod sentinela no nó do control plane** — Manifesto em /etc/kubernetes/manifests no nó do control plane.
- **T11 (7%) HPA web — mínimo 3, máximo 5, 70% de CPU** — kubectl -n prova autoscale deploy web --min=3 --max=5 --cpu-percent=70
- **T12 (10%) HTTPRoute prova-rota entrega prova.exemplo.local no Service web** — Já existe o Gateway prova-gw no namespace. parentRefs, hostnames e um backendRef para web:80.
- **T13 (12%) Snapshot do etcd em /opt/prova/etcd.db no nó do control plane** — etcdctl snapshot save com --cacert, --cert e --key tirados de /etc/kubernetes/manifests/etcd.yaml.

## Antes de gravar
- [ ] `ambiente/cka lab 92` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 92` depois
