# Resolução do lab 33 — ServiceAccount com permissão de cluster

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 33
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/33-serviceaccounts/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 33`)

## Abertura (até 20 segundos)

"Resolução do lab 33. Dê a uma aplicação identidade própria, permissão de leitura sobre os nós e um token com validade curta."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 33`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. ServiceAccount coletor no namespace monitor, usada pelo pod agente
2. A coletor lista e lê nós do cluster inteiro, e não consegue apagar nem ler Secrets
3. ~/cka/33/token.txt tem um token válido da coletor

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"A conta e o pod que a usa. Sem serviceAccountName, o pod usaria a conta default do namespace."

```bash
kubectl -n monitor create serviceaccount coletor
kubectl -n monitor run agente --image=busybox:1.37 --overrides='{"spec":{"serviceAccountName":"coletor"}}' --command -- sleep 360000
kubectl -n monitor wait --for=condition=Ready pod/agente --timeout=120s
```

### Passo 2

"Nó é recurso do cluster: Role e RoleBinding não servem. ClusterRole define o quê, ClusterRoleBinding define quem."

```bash
kubectl create clusterrole leitor-de-nos --verb=get,list,watch --resource=nodes
```

### Passo 3

"O sujeito de uma ServiceAccount é sempre <namespace>:<nome>."

```bash
kubectl create clusterrolebinding coletor-nos --clusterrole=leitor-de-nos --serviceaccount=monitor:coletor
kubectl auth can-i list nodes --as=system:serviceaccount:monitor:coletor
kubectl auth can-i delete nodes --as=system:serviceaccount:monitor:coletor || true
```

### Passo 4

"Token sob demanda, com validade. Não existe mais Secret de token criado automaticamente."

```bash
kubectl -n monitor create token coletor --duration=1h > ~/cka/33/token.txt
```

## Conferência

```bash
ambiente/cka verificar 33
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **ServiceAccount coletor no namespace monitor, usada pelo pod agente** — kubectl -n monitor create serviceaccount coletor. No pod: spec.serviceAccountName (kubectl run aceita --overrides, ou gere o YAML com --dry-run=client -o yaml).
- **A coletor lista e lê nós do cluster inteiro, e não consegue apagar nem ler Secrets** — Nó não tem namespace: precisa de ClusterRole e ClusterRoleBinding. kubectl create clusterrole leitor-de-nos --verb=get,list,watch --resource=nodes e kubectl create clusterrolebinding ... --serviceaccount=monitor:coletor
- **~/cka/33/token.txt tem um token válido da coletor** — kubectl -n monitor create token coletor --duration=1h > ~/cka/33/token.txt

## Antes de gravar
- [ ] `ambiente/cka lab 33` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 33` depois
