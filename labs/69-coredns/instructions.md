# Lab 69 — CoreDNS

**Cenário.** Depois de uma mudança no DNS do cluster, as aplicações não acham mais umas às outras pelo nome.

**Onde:** CoreDNS fica em `kube-system` (Deployment `coredns`, ConfigMap `coredns`). O Service de teste é o
`painel`, no namespace `nomes`. Arquivos em `~/cka/69/`.

## Tarefas
1. Faça os pods voltarem a resolver nomes de Service, como `painel.nomes.svc.cluster.local`.
2. Faça o nome `legado.empresa.internal` resolver para `10.10.10.10` dentro do cluster.
3. Deixe o CoreDNS com **3 réplicas**.
4. De dentro de um pod, resolva `painel.nomes.svc.cluster.local` e grave a saída em `~/cka/69/painel.txt`.

## Para investigar
```bash
kubectl -n nomes run t --rm -it --restart=Never --image=busybox:1.37 -- nslookup painel.nomes.svc.cluster.local
kubectl -n nomes run t --rm -it --restart=Never --image=busybox:1.37 -- cat /etc/resolv.conf
kubectl -n kube-system get cm coredns -o yaml
kubectl -n kube-system logs -l k8s-app=kube-dns --tail=20
```
O CoreDNS recarrega o Corefile sozinho (plugin `reload`), mas pode levar até dois minutos.
Um `rollout restart` aplica na hora.

Corrigir: `ambiente/cka verificar 69`
