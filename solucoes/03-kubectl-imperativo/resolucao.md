# Resolução do lab 03 — kubectl rápido — comandos imperativos e geração de YAML

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 03
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/03-kubectl-imperativo/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 03`)

## Abertura (até 20 segundos)

"Resolução do lab 03. Crie recursos sem escrever YAML à mão, gere manifestos com dry-run e extraia dados com jsonpath."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 03`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Pod web (nginx) com o label camada=front, Running, no namespace treino
2. Deployment api com 3 réplicas prontas, exposto pelo Service api na porta 80
3. Arquivo ~/cka/03/job.yaml com um Job relatorio válido, gerado sem criar nada no cluster
4. Arquivo ~/cka/03/nos.txt com uma linha por nó — nome e versão do kubelet

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Pod com label: `run` cria um pod só; --labels evita editar depois."

```bash
kubectl -n treino run web --image=nginx:1.27-alpine --labels=camada=front
```

### Passo 2

"Deployment + Service. `expose` copia o seletor do Deployment: não há como errar o label."

```bash
kubectl -n treino create deployment api --image=nginx:1.27-alpine --replicas=3
kubectl -n treino expose deployment api --port=80
kubectl -n treino rollout status deployment/api --timeout=120s
kubectl -n treino wait --for=condition=Ready pod/web --timeout=120s
```

### Passo 3

"--dry-run=client -o yaml: o kubectl monta o objeto e imprime, sem falar com o cluster. Tudo depois de `--` é o comando do container."

```bash
kubectl create job relatorio --image=busybox:1.37 --dry-run=client -o yaml -- date > ~/cka/03/job.yaml
```

### Passo 4

"custom-columns é o jeito mais curto de montar uma tabela com os campos que você quer."

```bash
kubectl get nodes --no-headers \
  -o custom-columns=NOME:.metadata.name,VERSAO:.status.nodeInfo.kubeletVersion > ~/cka/03/nos.txt
```

## Conferência

```bash
ambiente/cka verificar 03
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Pod web (nginx) com o label camada=front, Running, no namespace treino** — kubectl -n treino run web --image=nginx:1.27-alpine --labels=camada=front
- **Deployment api com 3 réplicas prontas, exposto pelo Service api na porta 80** — kubectl create deployment ... --replicas=3 e depois kubectl expose deployment ... --port=80
- **Arquivo ~/cka/03/job.yaml com um Job relatorio válido, gerado sem criar nada no cluster** — kubectl create job relatorio --image=busybox:1.37 --dry-run=client -o yaml -- date > ~/cka/03/job.yaml
- **Arquivo ~/cka/03/nos.txt com uma linha por nó — nome e versão do kubelet** — kubectl get nodes -o custom-columns=NOME:.metadata.name,VERSAO:.status.nodeInfo.kubeletVersion --no-headers

## Antes de gravar
- [ ] `ambiente/cka lab 03` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 03` depois
