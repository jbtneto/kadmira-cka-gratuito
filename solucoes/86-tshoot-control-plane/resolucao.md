# Resolução do lab 86 — Troubleshooting do control plane — scheduler e controller-manager

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 86
- **Duração alvo**: 10 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/86-tshoot-control-plane/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 86`)

## Abertura (até 20 segundos)

"Resolução do lab 86. Pods novos ficam Pending e um Deployment não escala. Dois componentes do control plane estão fora. Conserte os manifestos dos static pods."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 86`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O kube-scheduler está Running e o pod agendado saiu de Pending
2. O kube-controller-manager está Running e o Deployment escala chegou a 3 réplicas

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Visão geral: quais componentes não estão 1/1 Running?"

```bash
kubectl -n kube-system get pods | grep -E 'scheduler|controller-manager' || true
```

### Passo 2

"Scheduler em CrashLoopBackOff. O log diz que não achou .../scheduler-novo.conf."

```bash
kubectl -n kube-system logs "kube-scheduler-cka-control-plane" --tail=3 || true
# dentro do nó cka-control-plane:
sh -c 'ls /etc/kubernetes/*.conf'
```

### Passo 3

"O arquivo que existe é scheduler.conf. Corrige o argumento no manifesto."

```bash
# dentro do nó cka-control-plane:
sed -i 's#scheduler-novo\.conf#scheduler.conf#' /etc/kubernetes/manifests/kube-scheduler.yaml
```

### Passo 4

"Controller-manager em ErrImagePull/ImagePullBackOff: a tag não existe. A versão certa é a mesma dos outros componentes: copie a do kube-apiserver."

```bash
tag="$(no "cka-control-plane" sed -n 's#.*image: .*kube-apiserver:\(.*\)#\1#p' /etc/kubernetes/manifests/kube-apiserver.yaml)"
# dentro do nó cka-control-plane:
sed -i "s#\(image: .*kube-controller-manager\):.*#\1:$tag#" /etc/kubernetes/manifests/kube-controller-manager.yaml
```

### Passo 5

"O kubelet recria os static pods. Depois, scheduler agenda o pod e o controller cria as réplicas."

```bash
kubectl -n comando wait --for=condition=Ready pod/agendado --timeout=180s
kubectl -n comando rollout status deploy/escala --timeout=180s
```

## Conferência

```bash
ambiente/cka verificar 86
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O kube-scheduler está Running e o pod agendado saiu de Pending** — kubectl -n kube-system get pods e kubectl -n kube-system logs kube-scheduler-<nó> (ou crictl logs no nó). O erro cita um arquivo que não existe: compare com ls /etc/kubernetes/*.conf e corrija /etc/kubernetes/manifests/kube-scheduler.yaml.
- **O kube-controller-manager está Running e o Deployment escala chegou a 3 réplicas** — ErrImagePull num componente do control plane: a tag da imagem no manifesto está errada. Use a mesma versão do kube-apiserver.

## Antes de gravar
- [ ] `ambiente/cka lab 86` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 86` depois
