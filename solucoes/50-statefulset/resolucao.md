# Resolução do lab 50 — StatefulSet e Service headless

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 50
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/50-statefulset/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 50`)

## Abertura (até 20 segundos)

"Resolução do lab 50. Suba um conjunto de pods com identidade fixa e um volume para cada um, resolva o nome DNS de um pod específico e veja o que acontece com os volumes ao reduzir."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 50`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Service db do tipo headless (sem ClusterIP), porta 80, para os pods app=db
2. StatefulSet db ligado ao Service db, com um volume de 50Mi por pod montado em /usr/share/nginx/html
3. Arquivo ~/cka/50/db-1.txt com a resolução DNS do pod db-1 pelo nome estável
4. StatefulSet reduzido para 2 réplicas, com o PVC do pod removido preservado

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Headless = clusterIP None. O DNS passa a devolver os IPs dos pods e cria um nome para cada pod."

```bash
kubectl -n banco create service clusterip db --clusterip=None --tcp=80:80
```

### Passo 2

"StatefulSet: serviceName liga ao Service headless; volumeClaimTemplates cria um PVC por pod."

```bash
cat <<'YAML' | kubectl -n banco apply -f -
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: db
spec:
  serviceName: db
  replicas: 3
  selector:
    matchLabels: { app: db }
  template:
    metadata:
      labels: { app: db }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: nginx
          image: nginx:1.27-alpine
          ports: [{ containerPort: 80 }]
          volumeMounts:
            - { name: dados, mountPath: /usr/share/nginx/html }
  volumeClaimTemplates:
    - metadata:
        name: dados
      spec:
        accessModes: [ReadWriteOnce]
        resources:
          requests:
            storage: 50Mi
YAML
```

### Passo 3

"Os pods nascem em ordem: db-0, depois db-1, depois db-2. Cada um espera o anterior ficar pronto."

```bash
kubectl -n banco rollout status statefulset/db --timeout=300s
```

### Passo 4

"Nome estável: <pod>.<service>.<namespace>.svc.cluster.local"

```bash
kubectl -n banco run dns-sts --rm -i --restart=Never --quiet --image=busybox:1.37 -- \
  nslookup db-1.db.banco.svc.cluster.local > ~/cka/50/db-1.txt
cat ~/cka/50/db-1.txt
```

### Passo 5

"Reduzir remove do maior índice para o menor. O PVC fica: os dados esperam o pod voltar."

```bash
kubectl -n banco scale statefulset db --replicas=2
kubectl -n banco get pods,pvc
```

## Conferência

```bash
ambiente/cka verificar 50
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Service db do tipo headless (sem ClusterIP), porta 80, para os pods app=db** — kubectl -n banco create service clusterip db --clusterip=None --tcp=80:80 (o seletor fica app=db)
- **StatefulSet db ligado ao Service db, com um volume de 50Mi por pod montado em /usr/share/nginx/html** — Copie o exemplo da página 'StatefulSet Basics': serviceName, selector, template e volumeClaimTemplates.
- **Arquivo ~/cka/50/db-1.txt com a resolução DNS do pod db-1 pelo nome estável** — O nome é <pod>.<service>.<namespace>.svc.cluster.local. Resolva de dentro de um pod: kubectl -n banco run t --rm -i --restart=Never --image=busybox:1.37 -- nslookup db-1.db.banco.svc.cluster.local
- **StatefulSet reduzido para 2 réplicas, com o PVC do pod removido preservado** — kubectl -n banco scale statefulset db --replicas=2. Confira kubectl -n banco get pvc: o dados-db-2 continua lá.

## Antes de gravar
- [ ] `ambiente/cka lab 50` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 50` depois
