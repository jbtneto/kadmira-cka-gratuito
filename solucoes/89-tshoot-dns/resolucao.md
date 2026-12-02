# Resolução do lab 89 — Troubleshooting — o DNS do cluster parou

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 89
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/89-tshoot-dns/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 89`)

## Abertura (até 20 segundos)

"Resolução do lab 89. Nenhum nome resolve em nenhum namespace, e a aplicação não mudou. Há dois defeitos no DNS do cluster, em kube-system. Ache e conserte."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 89`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O CoreDNS tem 2 réplicas prontas
2. O Service kube-dns tem os pods do CoreDNS como endpoints
3. O pod cliente (namespace diagnostico) resolve e acessa o Service web pelo nome

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Pelo ClusterIP a aplicação responde: rede de pods e kube-proxy estão bons. O problema é só o nome."

```bash
ip_svc="$(kubectl -n diagnostico get svc web -o jsonpath='{.spec.clusterIP}')"
kubectl -n diagnostico exec cliente -- wget -qO- -T 3 "http://$ip_svc"
kubectl -n diagnostico exec cliente -- nslookup web || true
```

### Passo 2

"O resolv.conf do pod aponta para o ClusterIP do Service kube-dns. Então: o Service tem endpoints?"

```bash
kubectl -n kube-system get deploy coredns
kubectl -n kube-system get endpointslices -l kubernetes.io/service-name=kube-dns
```

### Passo 3

"Primeiro defeito: o Deployment do CoreDNS está com 0 réplicas."

```bash
kubectl -n kube-system scale deploy coredns --replicas=2
kubectl -n kube-system rollout status deploy/coredns --timeout=180s
```

### Passo 4

"Os pods subiram e o Service continua sem endpoints: segundo defeito. O seletor do Service não bate com os labels dos pods."

```bash
kubectl -n kube-system get svc kube-dns -o jsonpath='{.spec.selector}{"\n"}'
kubectl -n kube-system get pods -l k8s-app=kube-dns --show-labels
kubectl -n kube-system patch svc kube-dns --type=merge -p '{"spec":{"selector":{"k8s-app":"kube-dns"}}}'
```

### Passo 5

"Confere pelo nome."

```bash
kubectl -n diagnostico exec cliente -- wget -qO- -T 3 http://web
```

## Conferência

```bash
ambiente/cka verificar 89
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O CoreDNS tem 2 réplicas prontas** — kubectl -n kube-system get deploy coredns. Réplicas em 0: kubectl -n kube-system scale deploy coredns --replicas=2
- **O Service kube-dns tem os pods do CoreDNS como endpoints** — Pods de pé e Service sem endpoints: compare kubectl -n kube-system get svc kube-dns -o jsonpath='{.spec.selector}' com os labels dos pods (k8s-app=kube-dns).
- **O pod cliente (namespace diagnostico) resolve e acessa o Service web pelo nome** — kubectl -n diagnostico exec cliente -- nslookup web e wget -qO- http://web. Só funciona com os dois defeitos corrigidos.

## Antes de gravar
- [ ] `ambiente/cka lab 89` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 89` depois
