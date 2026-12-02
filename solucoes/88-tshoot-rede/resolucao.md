# Resolução do lab 88 — Troubleshooting de rede — do pod ao Service

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 88
- **Duração alvo**: 10 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/88-tshoot-rede/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 88`)

## Abertura (até 20 segundos)

"Resolução do lab 88. O cliente não consegue falar com o painel. Há três defeitos em camadas diferentes — kube-proxy, Service e NetworkPolicy."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 88`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O kube-proxy roda em todos os nós
2. O Service painel tem endpoints
3. O pod cliente recebe a resposta do painel pelo nome do Service

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"kube-proxy: DESIRED 0. O DaemonSet ganhou um nodeSelector (manutencao=concluida) que nenhum nó atende. Sem kube-proxy, o ClusterIP de Services novos não vira regra em nó nenhum."

```bash
kubectl -n kube-system get ds kube-proxy
kubectl -n kube-system get ds kube-proxy -o jsonpath='{.spec.template.spec.nodeSelector}'; echo
kubectl -n kube-system patch ds kube-proxy --type=json -p='[{"op":"remove","path":"/spec/template/spec/nodeSelector/manutencao"}]'
kubectl -n kube-system rollout status ds/kube-proxy --timeout=180s
```

### Passo 2

"Service sem endpoints utilizáveis: o targetPort é o NOME 'web', mas a porta do container se chama 'http'."

```bash
kubectl -n malha get deploy painel -o jsonpath='{.spec.template.spec.containers[0].ports}'; echo
kubectl -n malha patch svc painel --type=json -p='[{"op":"replace","path":"/spec/ports/0/targetPort","value":"http"}]'
```

### Passo 3

"A política manutencao-cliente seleciona o cliente com policyTypes Egress e nenhuma regra: bloqueia toda a saída, inclusive o DNS. Era temporária; remove."

```bash
kubectl -n malha describe networkpolicy manutencao-cliente | head -12
kubectl -n malha delete networkpolicy manutencao-cliente
kubectl -n malha exec cliente -- wget -q -T 4 -O- http://painel | head -4
```

## Conferência

```bash
ambiente/cka verificar 88
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O kube-proxy roda em todos os nós** — kubectl -n kube-system get ds kube-proxy: DESIRED 0. Veja o nodeSelector do DaemonSet: nenhum nó tem aquele label. O certo é kubernetes.io/os: linux.
- **O Service painel tem endpoints** — O targetPort do Service é um nome de porta. Compare com o nome da porta no container: kubectl -n malha get deploy painel -o yaml | grep -A3 ports
- **O pod cliente recebe a resposta do painel pelo nome do Service** — kubectl -n malha get networkpolicy: uma política de manutenção bloqueia toda a saída do cliente (inclusive DNS). Ela não deveria mais existir.

## Antes de gravar
- [ ] `ambiente/cka lab 88` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 88` depois
