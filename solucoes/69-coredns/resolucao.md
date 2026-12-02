# Resolução do lab 69 — CoreDNS — resolver, consertar e personalizar

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 69
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/69-coredns/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 69`)

## Abertura (até 20 segundos)

"Resolução do lab 69. O DNS do cluster parou de resolver nomes de Service. Conserte o Corefile, acrescente um nome estático e aumente as réplicas."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 69`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Pods voltaram a resolver nomes de Service (painel.nomes.svc.cluster.local)
2. O nome legado.empresa.internal resolve para 10.10.10.10 dentro do cluster
3. CoreDNS com 3 réplicas prontas
4. Arquivo ~/cka/69/painel.txt com a resolução do Service painel feita de dentro de um pod

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
f=~/cka/69/Corefile
```

### Passo 2

"O plugin kubernetes responde pela zona errada (cluster.interno). O domínio do cluster é cluster.local: é o que está no /etc/resolv.conf dos pods e no kubelet (clusterDomain)."

```bash
kubectl -n kube-system get cm coredns -o jsonpath='{.data.Corefile}' > "$f"
grep -n kubernetes "$f"
sed -i.bak 's/kubernetes cluster\.interno/kubernetes cluster.local/' "$f"
```

### Passo 3

"Nome estático com o plugin hosts. Só pode existir um bloco hosts: se já houver, acrescenta a linha nele; se não, cria o bloco antes do forward, com fallthrough para os outros nomes seguirem adiante."

```bash
if grep -qE '^[[:space:]]*hosts[[:space:]]*\{' "$f"; then
  awk '{print} /^[[:space:]]*hosts[[:space:]]*\{/ {print "           10.10.10.10 legado.empresa.internal"}' "$f" > "$f.novo"
else
  awk '/^[[:space:]]*forward / {print "        hosts {\n           10.10.10.10 legado.empresa.internal\n           fallthrough\n        }"} {print}' "$f" > "$f.novo"
fi
mv "$f.novo" "$f"
cat "$f"
kubectl -n kube-system create configmap coredns --from-file=Corefile="$f" --dry-run=client -o yaml | kubectl apply -f -
rm -f "$f" "$f.bak"
```

### Passo 4

"Réplicas e aplicação imediata da configuração."

```bash
kubectl -n kube-system scale deploy coredns --replicas=3
kubectl -n kube-system rollout restart deploy coredns
kubectl -n kube-system rollout status deploy coredns --timeout=180s
```

### Passo 5

"Teste de dentro de um pod: é de lá que a resolução importa."

```bash
kubectl -n nomes run dns-solucao --rm -i --restart=Never --quiet --image=busybox:1.37 -- \
  nslookup painel.nomes.svc.cluster.local > ~/cka/69/painel.txt
cat ~/cka/69/painel.txt
```

## Conferência

```bash
ambiente/cka verificar 69
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Pods voltaram a resolver nomes de Service (painel.nomes.svc.cluster.local)** — kubectl -n kube-system get cm coredns -o yaml: confira a zona do plugin kubernetes. Depois de corrigir, kubectl -n kube-system rollout restart deploy coredns.
- **O nome legado.empresa.internal resolve para 10.10.10.10 dentro do cluster** — Plugin hosts no Corefile: hosts { 10.10.10.10 legado.empresa.internal / fallthrough }. Só pode haver um bloco hosts por servidor.
- **CoreDNS com 3 réplicas prontas** — kubectl -n kube-system scale deploy coredns --replicas=3
- **Arquivo ~/cka/69/painel.txt com a resolução do Service painel feita de dentro de um pod** — kubectl -n nomes run t --rm -i --restart=Never --image=busybox:1.37 -- nslookup painel.nomes.svc.cluster.local > ~/cka/69/painel.txt

## Antes de gravar
- [ ] `ambiente/cka lab 69` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 69` depois
