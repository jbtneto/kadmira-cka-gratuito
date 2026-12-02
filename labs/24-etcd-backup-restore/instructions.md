# Lab 24 — Backup e restauração do etcd

**Cenário.** Antes de uma manutenção, você tira um backup do etcd. A manutenção dá errado e apaga recursos
da loja. Você precisa voltar o cluster ao estado do backup.

**Onde:** nó do control plane (`ambiente/cka ssh cka-control-plane`). Lá existem `etcdctl` e `etcdutl`.

## Parte 1 — backup
1. Tire um snapshot do etcd e salve em `/opt/backup/etcd-snapshot.db`.

Os dados de conexão (endpoint, CA, certificado e chave) estão no manifesto do static pod do etcd.

## Parte 2 — o acidente
Rode exatamente isto, depois do snapshot:

```bash
kubectl -n loja create configmap depois-do-backup --from-literal=x=1
kubectl -n loja delete deployment vitrine
kubectl -n loja delete configmap pedidos
```

## Parte 3 — restauração
2. Restaure o snapshot no diretório `/var/lib/etcd-restore`.
3. Faça o etcd passar a usar esse diretório.
4. Reinicie o `kube-apiserver` (ele guarda cache do estado antigo) e espere a API voltar.

## O que será verificado
- O snapshot existe e é válido.
- O etcd usa `/var/lib/etcd-restore`.
- `pedidos` e `vitrine` voltaram; `depois-do-backup` sumiu (ele nasceu depois do snapshot).

> Enquanto o etcd e o apiserver reiniciam, o `kubectl` falha por um ou dois minutos. É esperado.
> Para reiniciar um static pod sem mexer no manifesto: `crictl ps --name kube-apiserver -q | xargs crictl stop`.

Corrigir: `ambiente/cka verificar 24`

> **Depois deste lab.** Restaurar o etcd faz o cluster "voltar no tempo". Se, mais tarde, pods ficarem sem rede
> ou presos em `Terminating`, recrie o cluster com `ambiente/cka reset` (leva cerca de um minuto).
