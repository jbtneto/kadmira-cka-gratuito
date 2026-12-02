# Resolução do lab 22 — kubeadm — atualizar o cluster para a próxima versão

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 22
- **Duração alvo**: 15 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/22-kubeadm-upgrade/solucao.sh`, que **ainda não passou** pelo teste automático (depende de kind ou helm)

## Abertura (até 20 segundos)

"Resolução do lab 22. Atualize um cluster kubeadm da v1.36 para a v1.37 — control plane primeiro, worker depois — sem perder a aplicação que roda nele."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 22`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O control plane está na v1.37 (API e kubelet)
2. O worker está na v1.37
3. Os dois nós estão Ready e aceitando pods, e a aplicação loja continua com 2 réplicas prontas

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
export KUBECONFIG=~/.kube/cka-kubeadm.config
cp="cka-kubeadm-control-plane"
w="cka-kubeadm-worker"
alvo=v1.37          # v1.37
repo() { # aponta o repositório apt do nó para a versão menor nova
  docker exec "$1" sh -c "
    curl -fsSL https://pkgs.k8s.io/core:/stable:/$alvo/deb/Release.key -o /etc/apt/keyrings/kubernetes-apt-keyring.asc
    sed -i 's#/stable:/v[0-9.]*/deb/#/stable:/$alvo/deb/#' /etc/apt/sources.list.d/kubernetes.list
    apt-get update -qq"
}
```

### Passo 2

"---------- CONTROL PLANE ---------- Repositório novo e descoberta da versão exata do pacote."

```bash
repo "cka-kubeadm-control-plane"
pacote="$(docker exec "cka-kubeadm-control-plane" sh -c "apt-cache madison kubeadm | awk '{print \$3}' | head -1")"   # ex.: 1.37.2-1.1
versao="v${pacote%%-*}"                                                                          # ex.: v1.37.2
echo "pacote $pacote, versão $versao"
```

> Este bloco saiu do script com aspas e barras de escape. Na gravação, digite os comandos
> equivalentes um a um, como no roteiro da aula 22.

### Passo 3

"Atualiza SÓ o kubeadm. (na prova: apt-mark unhold kubeadm antes, apt-mark hold depois)"

```bash
# dentro do nó cka-kubeadm-control-plane:
sh -c "apt-get install -y --allow-change-held-packages kubeadm=$pacote && kubeadm version -o short"
```

### Passo 4

"Plano e aplicação. O apply troca as imagens dos static pods do control plane, um a um."

```bash
# dentro do nó cka-kubeadm-control-plane:
kubeadm upgrade plan --ignore-preflight-errors=all
# dentro do nó cka-kubeadm-control-plane:
kubeadm upgrade apply "$versao" -y --ignore-preflight-errors=all
```

### Passo 5

"Drain, kubelet e kubectl novos, restart, uncordon."

```bash
kubectl drain "cka-kubeadm-control-plane" --ignore-daemonsets --delete-emptydir-data
# dentro do nó cka-kubeadm-control-plane:
sh -c "apt-get install -y --allow-change-held-packages kubelet=$pacote kubectl=$pacote &&
  systemctl daemon-reload && systemctl restart kubelet"
kubectl uncordon "cka-kubeadm-control-plane"
```

### Passo 6

"---------- WORKER ----------"

```bash
repo "cka-kubeadm-worker"
# dentro do nó cka-kubeadm-worker:
sh -c "apt-get install -y --allow-change-held-packages kubeadm=$pacote"
```

### Passo 7

"No worker é 'upgrade node': só atualiza a configuração local do kubelet."

```bash
# dentro do nó cka-kubeadm-worker:
kubeadm upgrade node --ignore-preflight-errors=all
kubectl drain "cka-kubeadm-worker" --ignore-daemonsets --delete-emptydir-data
# dentro do nó cka-kubeadm-worker:
sh -c "apt-get install -y --allow-change-held-packages kubelet=$pacote kubectl=$pacote &&
  systemctl daemon-reload && systemctl restart kubelet"
kubectl uncordon "cka-kubeadm-worker"
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl -n loja rollout status deploy/loja --timeout=180s
kubectl get nodes
```

## Conferência

```bash
ambiente/cka verificar 22
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O control plane está na v1.37 (API e kubelet)** — Troque o repositório apt para v1.37, apt-get install kubeadm, kubeadm upgrade plan, kubeadm upgrade apply v1.37.x. Depois drain, apt-get install kubelet kubectl, systemctl restart kubelet, uncordon.
- **O worker está na v1.37** — No worker é kubeadm upgrade node (não apply). O drain e o uncordon são feitos a partir de onde há kubectl.
- **Os dois nós estão Ready e aceitando pods, e a aplicação loja continua com 2 réplicas prontas** — Não esqueça o kubectl uncordon em cada nó depois de atualizar o kubelet.

## Antes de gravar
- [ ] `ambiente/cka lab 22` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 22` depois
