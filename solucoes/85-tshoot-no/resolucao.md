# Resolução do lab 85 — Troubleshooting de nós — worker NotReady

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 85
- **Duração alvo**: 10 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/85-tshoot-no/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 85`)

## Abertura (até 20 segundos)

"Resolução do lab 85. Um worker está NotReady e o outro não recebe pods. Entre nos nós, leia o systemd e o journal do kubelet e devolva o cluster ao normal."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 85`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O primeiro worker voltou a ficar Ready, com o kubelet ativo e habilitado
2. O segundo worker aceita pods de novo
3. O Deployment ronda tem as 4 réplicas prontas

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"NotReady quase sempre é o kubelet. Primeiro o estado do serviço..."

```bash
# dentro do nó cka-worker:
systemctl is-active kubelet || true      # inactive
# dentro do nó cka-worker:
systemctl is-enabled kubelet || true     # disabled
```

### Passo 2

"...ligar e habilitar..."

```bash
# dentro do nó cka-worker:
systemctl enable --now kubelet
```

### Passo 3

"...e ver se ficou de pé. Não ficou: o journal mostra 'unable to load client CA file ...ca-antigo.crt'."

```bash
# dentro do nó cka-worker:
sh -c 'journalctl -u kubelet --no-pager | grep -i "client ca\|failed" | tail -3' || true
# dentro do nó cka-worker:
grep -n clientCAFile /var/lib/kubelet/config.yaml
```

### Passo 4

"O arquivo certo é o ca.crt que existe na mesma pasta. Corrige e reinicia."

```bash
# dentro do nó cka-worker:
sh -c "sed -i 's#-antigo\.crt#.crt#' /var/lib/kubelet/config.yaml && systemctl restart kubelet"
```

### Passo 5

"SchedulingDisabled = cordon. O uncordon desfaz."

```bash
kubectl uncordon "cka-worker2"
```

### Passo 6

"Esperar o nó e o Deployment."

```bash
kubectl -n plantao rollout status deploy/ronda --timeout=300s
kubectl get nodes
```

## Conferência

```bash
ambiente/cka verificar 85
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O primeiro worker voltou a ficar Ready, com o kubelet ativo e habilitado** — No nó: systemctl status kubelet e journalctl -u kubelet --no-pager | tail -20. São dois problemas: o serviço está parado e desabilitado, e há um caminho errado em /var/lib/kubelet/config.yaml.
- **O segundo worker aceita pods de novo** — SchedulingDisabled na coluna STATUS: alguém fez cordon e esqueceu. kubectl uncordon <nó>.
- **O Deployment ronda tem as 4 réplicas prontas** — Com os dois workers de volta, os pods Pending são agendados sozinhos.

## Antes de gravar
- [ ] `ambiente/cka lab 85` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 85` depois
