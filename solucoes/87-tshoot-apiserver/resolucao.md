# Resolução do lab 87 — Troubleshooting do kube-apiserver — quando o kubectl não responde

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 87
- **Duração alvo**: 10 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/87-tshoot-apiserver/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 87`)

## Abertura (até 20 segundos)

"Resolução do lab 87. A API está fora do ar e o kubectl não ajuda. Dentro do nó, com crictl e o journal, ache e conserte os dois defeitos do manifesto do kube-apiserver."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 87`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. A API voltou a responder
2. O cluster cria pods de novo (o Deployment prova tem 2 réplicas prontas)

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Sem API, o ponto de partida é o runtime: o container do apiserver existe e está morrendo."

```bash
# dentro do nó cka-control-plane:
sh -c 'crictl ps -a --name kube-apiserver | head -4' || true
# dentro do nó cka-control-plane:
sh -c 'crictl logs $(crictl ps -a --name kube-apiserver -q | head -1) 2>&1 | tail -4' || true
```

### Passo 2

"Um dos erros fala em conexão recusada na porta 2389. O etcd escuta na 2379 (está no manifesto dele)."

```bash
# dentro do nó cka-control-plane:
grep -n 'etcd-servers' /etc/kubernetes/manifests/kube-apiserver.yaml
# dentro do nó cka-control-plane:
sed -i 's#\(--etcd-servers=https://127.0.0.1\):2389#\1:2379#' /etc/kubernetes/manifests/kube-apiserver.yaml
```

### Passo 3

"O outro: 'open .../ca-nova.crt: no such file or directory'. O arquivo que existe é ca.crt."

```bash
# dentro do nó cka-control-plane:
grep -n 'client-ca-file' /etc/kubernetes/manifests/kube-apiserver.yaml
# dentro do nó cka-control-plane:
sed -i 's#-nova\.crt#.crt#' /etc/kubernetes/manifests/kube-apiserver.yaml
```

### Passo 4

"O kubelet recria o static pod. Controller-manager e scheduler voltam a falar com a API sozinhos."

```bash
kubectl get nodes
```

## Conferência

```bash
ambiente/cka verificar 87
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **A API voltou a responder** — No nó do control plane: crictl ps -a --name kube-apiserver e crictl logs <id>. O primeiro erro fala do etcd: compare a porta de --etcd-servers com a do etcd (2379). O segundo fala de um arquivo de CA que não existe.
- **O cluster cria pods de novo (o Deployment prova tem 2 réplicas prontas)** — Depois que a API volta, espere um minuto: controller-manager e scheduler se reconectam sozinhos.

## Antes de gravar
- [ ] `ambiente/cka lab 87` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 87` depois
