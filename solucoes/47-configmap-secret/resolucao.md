# Resolução do lab 47 — ConfigMaps e Secrets na prática

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 47
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/47-configmap-secret/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 47`)

## Abertura (até 20 segundos)

"Resolução do lab 47. Crie ConfigMap e Secret, injete-os como variáveis e como arquivos, e conserte um pod que não sobe por causa de uma chave que não existe."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 47`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. ConfigMap app-config e Secret db-credenciais criados com as chaves pedidas
2. O container do cadastro enxerga APP_MODO, APP_COR e DB_SENHA
3. O ConfigMap app-config está montado em /etc/app
4. O Deployment fila está Ready e com FILA_URL preenchida

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Criação imperativa. O Secret generic codifica em base64 sozinho."

```bash
kubectl -n cadastro create configmap app-config --from-literal=APP_MODO=producao --from-literal=APP_COR=verde
kubectl -n cadastro create secret generic db-credenciais --from-literal=usuario=app --from-literal=senha='S3nh4-Forte'
```

### Passo 2

"Um patch só, para gerar um rollout só: envFrom (ConfigMap inteiro), env com secretKeyRef e o volume. Na prova, `kubectl edit deploy cadastro` é o caminho natural; o resultado é o mesmo YAML."

```bash
kubectl -n cadastro patch deploy cadastro --type=strategic -p '
spec:
  template:
    spec:
      volumes:
        - name: cfg
          configMap: { name: app-config }
      containers:
        - name: app
          envFrom:
            - configMapRef: { name: app-config }
          env:
            - name: DB_SENHA
              valueFrom:
                secretKeyRef: { name: db-credenciais, key: senha }
          volumeMounts:
            - { name: cfg, mountPath: /etc/app }
'
kubectl -n cadastro rollout status deploy/cadastro --timeout=120s
```

### Passo 3

"O pod pede a chave URL; o ConfigMap tem a chave url. Chave de ConfigMap diferencia maiúscula de minúscula. Sem mexer no Deployment: acrescentar a chave que ele pede."

```bash
kubectl -n cadastro describe pod -l app=fila | grep -A2 -i 'warning' || true
kubectl -n cadastro patch configmap fila-config -p '{"data":{"URL":"amqp://fila:5672"}}'
```

### Passo 4

"O kubelet tenta de novo sozinho; não precisa apagar o pod."

```bash
kubectl -n cadastro rollout status deploy/fila --timeout=180s
```

## Conferência

```bash
ambiente/cka verificar 47
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **ConfigMap app-config e Secret db-credenciais criados com as chaves pedidas** — kubectl create configmap app-config --from-literal=... e kubectl create secret generic db-credenciais --from-literal=...
- **O container do cadastro enxerga APP_MODO, APP_COR e DB_SENHA** — envFrom com configMapRef para o ConfigMap inteiro; env com valueFrom.secretKeyRef para uma chave do Secret. kubectl set env deploy/cadastro --from=configmap/app-config ajuda.
- **O ConfigMap app-config está montado em /etc/app** — volumes: - name: cfg, configMap: { name: app-config } e volumeMounts: - name: cfg, mountPath: /etc/app
- **O Deployment fila está Ready e com FILA_URL preenchida** — kubectl -n cadastro describe pod -l app=fila mostra CreateContainerConfigError. Compare a chave pedida com as chaves do ConfigMap fila-config.

## Antes de gravar
- [ ] `ambiente/cka lab 47` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 47` depois
