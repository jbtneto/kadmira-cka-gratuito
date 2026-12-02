# Resolução do lab 20 — kubeadm — colocar um worker no cluster

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 20
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/20-kubeadm-join/solucao.sh`, que **ainda não passou** pelo teste automático (depende de kind ou helm)

## Abertura (até 20 segundos)

"Resolução do lab 20. Um cluster kubeadm tem só o control plane. O worker está preparado, mas fora. Gere o comando de join, traga o nó e confira os certificados."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 20`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O nó cka-kubeadm-worker faz parte do cluster e está Ready
2. O worker tem o label node-role.kubernetes.io/worker
3. Arquivo ~/cka/20/certificados.txt com a validade dos certificados do control plane

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
export KUBECONFIG=~/.kube/cka-kubeadm.config
cp="cka-kubeadm-control-plane"
w="cka-kubeadm-worker"
```

### Passo 2

"No control plane: gera um token novo e já imprime o comando completo (endereço, token e hash da CA). Tokens valem 24 horas; por isso não adianta procurar o comando do dia da instalação."

```bash
join="$(docker exec "cka-kubeadm-control-plane" kubeadm token create --print-join-command)"
echo "$join"
```

### Passo 3

"No worker: roda o comando. O --ignore-preflight-errors=all é só por serem containers (ver enunciado)."

```bash
# dentro do nó cka-kubeadm-worker:
sh -c "$join --ignore-preflight-errors=all"
```

### Passo 4

"O nó aparece como NotReady por alguns segundos, até o CNI configurar a rede dele. O papel que aparece em ROLES é só um label."

```bash
kubectl label node "cka-kubeadm-worker" node-role.kubernetes.io/worker=
```

### Passo 5

"Validade dos certificados: um ano por padrão; o upgrade com kubeadm renova."

```bash
# dentro do nó cka-kubeadm-control-plane:
kubeadm certs check-expiration > ~/cka/20/certificados.txt
kubectl get nodes
```

## Conferência

```bash
ambiente/cka verificar 20
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O nó cka-kubeadm-worker faz parte do cluster e está Ready** — No control plane: kubeadm token create --print-join-command. No worker: rode o comando impresso (neste ambiente, acrescente --ignore-preflight-errors=all, porque os nós são containers).
- **O worker tem o label node-role.kubernetes.io/worker** — kubectl label node cka-kubeadm-worker node-role.kubernetes.io/worker=
- **Arquivo ~/cka/20/certificados.txt com a validade dos certificados do control plane** — No control plane: kubeadm certs check-expiration

## Antes de gravar
- [ ] `ambiente/cka lab 20` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 20` depois
