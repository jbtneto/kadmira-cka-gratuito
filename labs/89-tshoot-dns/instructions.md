# Lab 89 — Troubleshooting do DNS do cluster

**Cenário.** Chamado: "nenhuma aplicação acha as outras pelo nome". No namespace `diagnostico`, o pod
`cliente` não consegue mais acessar o Service `web`. A aplicação não mudou.

## Tarefas
1. Descubra por que nenhum nome resolve. Há **dois** defeitos, e o segundo só aparece depois do primeiro.
2. Conserte os dois.
3. Confirme: `cliente` acessa `http://web` pelo nome.

## Como investigar
```bash
kubectl -n diagnostico exec cliente -- nslookup web
kubectl -n diagnostico exec cliente -- wget -qO- -T 3 http://<ClusterIP do web>      # pelo IP funciona?
kubectl -n diagnostico exec cliente -- cat /etc/resolv.conf
kubectl -n kube-system get deploy,svc,endpointslices | grep -E "dns|NAME"
```
Separe as camadas: se pelo ClusterIP funciona e pelo nome não, o problema é o DNS.

Corrigir: `ambiente/cka verificar 89`
