# Resolução do lab 37 — Helm — instalar e atualizar um componente do cluster

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 37
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/37-helm/solucao.sh`, que **ainda não passou** pelo teste automático (depende de kind ou helm)

## Abertura (até 20 segundos)

"Resolução do lab 37. Instale o metrics-server com Helm, passando os valores que este cluster exige, atualize a release e registre a configuração aplicada."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 37`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Repositório metrics-server adicionado ao Helm
2. Release metrics-server instalada em kube-system, com kubectl top nodes funcionando
3. Release atualizada para 2 réplicas, mantendo os valores anteriores
4. Arquivo ~/cka/37/valores.yaml com os valores aplicados na release

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Repositório: é só uma URL com um índice de charts."

```bash
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm repo update
```

### Passo 2

"Antes de instalar, olhe os valores que o chart aceita (helm show values). O que interessa aqui é `args`. --set com lista usa chaves: args={a,b}. As aspas evitam que o shell interprete as chaves."

```bash
helm install metrics-server metrics-server/metrics-server -n kube-system --set 'args={--kubelet-insecure-tls}'
kubectl -n kube-system rollout status deploy/metrics-server --timeout=180s
```

### Passo 3

"Upgrade. Sem --reuse-values, o que foi passado no install é esquecido e o args some."

```bash
helm upgrade metrics-server metrics-server/metrics-server -n kube-system --reuse-values --set replicas=2
kubectl -n kube-system rollout status deploy/metrics-server --timeout=180s
helm history metrics-server -n kube-system
```

### Passo 4

"Valores definidos por quem instalou (sem --all, não mostra os padrões do chart)."

```bash
helm get values metrics-server -n kube-system > ~/cka/37/valores.yaml
cat ~/cka/37/valores.yaml
```

## Conferência

```bash
ambiente/cka verificar 37
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Repositório metrics-server adicionado ao Helm** — helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/ && helm repo update
- **Release metrics-server instalada em kube-system, com kubectl top nodes funcionando** — helm install metrics-server metrics-server/metrics-server -n kube-system --set 'args={--kubelet-insecure-tls}'. Veja as opções com helm show values.
- **Release atualizada para 2 réplicas, mantendo os valores anteriores** — helm upgrade metrics-server metrics-server/metrics-server -n kube-system --reuse-values --set replicas=2
- **Arquivo ~/cka/37/valores.yaml com os valores aplicados na release** — helm get values metrics-server -n kube-system > ~/cka/37/valores.yaml

## Antes de gravar
- [ ] `ambiente/cka lab 37` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 37` depois
