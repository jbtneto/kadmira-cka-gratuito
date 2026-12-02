# Resolução do lab 84 — Troubleshooting de aplicações — quatro defeitos, um namespace

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 84
- **Duração alvo**: 10 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/84-tshoot-aplicacao/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 84`)

## Abertura (até 20 segundos)

"Resolução do lab 84. Nada funciona no namespace pane. Cada componente tem um defeito diferente. Diagnostique pelo status, pelos eventos e pelos logs."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 84`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O Deployment front tem as 2 réplicas prontas
2. O Deployment api está pronto
3. O Deployment fila parou de reiniciar e está pronto
4. O Service front responde

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"front — ImagePullBackOff. Os eventos mostram a tag 'alpnie': erro de digitação."

```bash
kubectl -n pane set image deploy/front nginx=nginx:1.27-alpine
kubectl -n pane rollout status deploy/front --timeout=180s
```

### Passo 2

"api — Pending. Evento: persistentvolumeclaim 'api-dados' not found. Cria o PVC (classe padrão do cluster)."

```bash
cat <<'YAML' | kubectl -n pane apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: api-dados
spec:
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 100Mi
YAML
kubectl -n pane rollout status deploy/api --timeout=180s
```

### Passo 3

"fila — CrashLoopBackOff. O log diz: variavel de ambiente FILA_MODO obrigatoria."

```bash
kubectl -n pane logs deploy/fila --tail=2 || true
kubectl -n pane set env deploy/fila FILA_MODO=ativo
kubectl -n pane rollout status deploy/fila --timeout=180s
```

### Passo 4

"Service front — sem endpoints: o selector diz app=frontend, os pods têm app=front."

```bash
kubectl -n pane patch svc front -p '{"spec":{"selector":{"app":"front"}}}'
kubectl -n pane get endpointslices -l kubernetes.io/service-name=front
```

## Conferência

```bash
ambiente/cka verificar 84
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O Deployment front tem as 2 réplicas prontas** — ImagePullBackOff: leia o nome da imagem com atenção em kubectl -n pane describe pod -l app=front.
- **O Deployment api está pronto** — Pending sem FailedScheduling de recurso: veja os eventos. O pod espera um PersistentVolumeClaim que não existe. Crie-o (100Mi basta).
- **O Deployment fila parou de reiniciar e está pronto** — kubectl -n pane logs deploy/fila (ou --previous) diz qual variável de ambiente falta.
- **O Service front responde** — kubectl -n pane get endpointslices: vazio. Compare o selector do Service com os labels dos pods.

## Antes de gravar
- [ ] `ambiente/cka lab 84` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 84` depois
