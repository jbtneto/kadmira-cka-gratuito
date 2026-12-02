# Resolução do lab 11 — Linux dentro do nó — systemd, journal e crictl

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 11
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/11-linux-no-no/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 11`)

## Abertura (até 20 segundos)

"Resolução do lab 11. Dentro de um worker, consulte serviços, conserte um serviço do systemd que não sobe, liste containers sem o kubectl e altere a configuração do kubelet."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 11`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Arquivo ~/cka/11/kubelet.txt com o estado do serviço kubelet do primeiro worker (ativo e habilitado)
2. O serviço coletor do primeiro worker está ativo e habilitado
3. Arquivo ~/cka/11/containers.txt com os nomes dos containers em execução no primeiro worker
4. O primeiro worker passou a aceitar no máximo 60 pods

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"is-active e is-enabled devolvem uma palavra cada. São as respostas que a tarefa quer."

```bash
{ no "cka-worker" systemctl is-active kubelet; no "cka-worker" systemctl is-enabled kubelet; } > ~/cka/11/kubelet.txt
```

### Passo 2

"status mostra 'activating (auto-restart)'; o journal mostra o motivo: Permission denied no ExecStart."

```bash
# dentro do nó cka-worker:
sh -c 'journalctl -u coletor --no-pager | tail -3' || true
# dentro do nó cka-worker:
ls -l /usr/local/bin/coletor.sh
```

### Passo 3

"O script não tem permissão de execução. chmod, e enable --now liga agora e no boot."

```bash
# dentro do nó cka-worker:
chmod +x /usr/local/bin/coletor.sh
# dentro do nó cka-worker:
systemctl enable --now coletor
# dentro do nó cka-worker:
systemctl restart coletor
```

### Passo 4

"crictl fala direto com o containerd. Com a API fora do ar, é o que sobra."

```bash
# dentro do nó cka-worker:
crictl ps -o json | grep '"name"' | sed 's/.*"name": *"\([^"]*\)".*/\1/' | sort -u > ~/cka/11/containers.txt
```

### Passo 5

"A configuração do kubelet é um arquivo YAML. Altera (ou acrescenta) maxPods e reinicia o serviço."

```bash
# dentro do nó cka-worker:
sh -c 'f=/var/lib/kubelet/config.yaml
  if grep -q "^maxPods:" $f; then sed -i "s/^maxPods:.*/maxPods: 60/" $f; else echo "maxPods: 60" >> $f; fi
  systemctl restart kubelet'
```

## Conferência

```bash
ambiente/cka verificar 11
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Arquivo ~/cka/11/kubelet.txt com o estado do serviço kubelet do primeiro worker (ativo e habilitado)** — No nó: systemctl is-active kubelet ; systemctl is-enabled kubelet. Uma resposta por linha.
- **O serviço coletor do primeiro worker está ativo e habilitado** — systemctl status coletor e journalctl -u coletor --no-pager | tail: Permission denied. O script existe, mas não é executável.
- **Arquivo ~/cka/11/containers.txt com os nomes dos containers em execução no primeiro worker** — No nó: crictl ps (coluna NAME). Em uma linha: crictl ps -o json | grep '"name"' ou crictl ps --format ... ; copiar da tela também vale.
- **O primeiro worker passou a aceitar no máximo 60 pods** — Campo maxPods em /var/lib/kubelet/config.yaml (acrescente a linha se não existir) e systemctl restart kubelet. Confira com kubectl describe node | grep -i pods.

## Antes de gravar
- [ ] `ambiente/cka lab 11` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 11` depois
