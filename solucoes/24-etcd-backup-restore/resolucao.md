# Resolução do lab 24 — Backup e restauração do etcd

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 24
- **Duração alvo**: 11 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/24-etcd-backup-restore/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 24`)

## Abertura (até 20 segundos)

"Resolução do lab 24. Tire um snapshot do etcd, provoque uma perda de dados e volte o cluster ao estado do snapshot."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 24`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Snapshot válido em /opt/backup/etcd-snapshot.db, no nó do control plane
2. O etcd roda a partir de /var/lib/etcd-restore e a API responde
3. O estado voltou — pedidos e vitrine existem, depois-do-backup não existe

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Backup. Nada de decorar caminho: o manifesto do etcd diz onde estão a CA, o certificado e a chave."

```bash
# dentro do nó cka-control-plane:
sh -c "
  flag() { grep -- \"--\$1=\" /etc/kubernetes/manifests/etcd.yaml | head -1 | cut -d= -f2; }
  ETCDCTL_API=3 etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert=\$(flag trusted-ca-file) --cert=\$(flag cert-file) --key=\$(flag key-file) \
    snapshot save /opt/backup/etcd-snapshot.db
  etcdutl snapshot status /opt/backup/etcd-snapshot.db -w table"
```

> Este bloco saiu do script com aspas e barras de escape. Na gravação, digite os comandos
> equivalentes um a um, como no roteiro da aula 24.

### Passo 2

"O acidente do enunciado."

```bash
kubectl -n loja create configmap depois-do-backup --from-literal=x=1
kubectl -n loja delete deployment vitrine
kubectl -n loja delete configmap pedidos
```

### Passo 3

"Restaurar em um diretório NOVO. O restore não mexe no etcd que está rodando."

```bash
# dentro do nó cka-control-plane:
etcdutl snapshot restore /opt/backup/etcd-snapshot.db --data-dir /var/lib/etcd-restore
```

### Passo 4

"Apontar o etcd para o diretório novo: basta trocar o hostPath do volume de dados. O mountPath e o --data-dir ficam como estão (são o caminho visto de dentro do container). O kubelet nota a mudança no arquivo e recria o pod do etcd."

```bash
# dentro do nó cka-control-plane:
sh -c "
  antigo=\$(grep -- '--data-dir=' /etc/kubernetes/manifests/etcd.yaml | cut -d= -f2)
  sed -i \"s#path: \$antigo\\\$#path: /var/lib/etcd-restore#\" /etc/kubernetes/manifests/etcd.yaml
  grep -n 'path:' /etc/kubernetes/manifests/etcd.yaml"
```

> Este bloco saiu do script com aspas e barras de escape. Na gravação, digite os comandos
> equivalentes um a um, como no roteiro da aula 24.

### Passo 5

"Reiniciar o kube-apiserver (e, por garantia, controller-manager, scheduler e kubelet). Sem isso o apiserver continua respondendo com o cache que tinha na memória: você restaura, lista os recursos e parece que nada mudou. Parar o container basta: o kubelet sobe outro, porque é static pod."

```bash
# dentro do nó cka-control-plane:
sh -c 'for c in kube-apiserver kube-controller-manager kube-scheduler; do crictl stop $(crictl ps --name $c -q); done
  systemctl restart kubelet'
```

### Passo 6

"Esperar a API voltar com o estado do snapshot. Reiniciar o kubelet dos workers. O cluster 'voltou no tempo': os kubelets ainda lembram de pods que a API não conhece mais, e sem o restart aparecem pods presos em Terminating."

```bash
# dentro do nó cka-worker:
systemctl restart kubelet
# dentro do nó cka-worker2:
systemctl restart kubelet
kubectl -n loja rollout status deploy/vitrine --timeout=180s
kubectl -n loja rollout status deploy/vitrine --timeout=180s
```

## Conferência

```bash
ambiente/cka verificar 24
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Snapshot válido em /opt/backup/etcd-snapshot.db, no nó do control plane** — Os caminhos de certificado estão no manifesto: grep -E 'cert|key|trusted' /etc/kubernetes/manifests/etcd.yaml. Use etcdctl snapshot save com --cacert, --cert e --key.
- **O etcd roda a partir de /var/lib/etcd-restore e a API responde** — etcdutl snapshot restore <arquivo> --data-dir /var/lib/etcd-restore e depois troque o hostPath do volume de dados no manifesto do etcd.
- **O estado voltou — pedidos e vitrine existem, depois-do-backup não existe** — Se depois-do-backup ainda aparece com o hostPath já trocado, o kube-apiserver está servindo cache antigo. No nó: crictl ps --name kube-apiserver -q | xargs crictl stop (o kubelet sobe outro).

## Antes de gravar
- [ ] `ambiente/cka lab 24` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 24` depois
