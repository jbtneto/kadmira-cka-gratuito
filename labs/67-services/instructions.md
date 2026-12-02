# Lab 67 — Services

**Onde:** namespace `rede`. Arquivos em `~/cka/67/`. Os pods respondem o próprio nome (`catalogo` ou `busca`)
na porta 80.

## Tarefas
1. Crie o Service `catalogo`, do tipo ClusterIP, na porta **8080**, entregando na porta 80 dos pods do
   Deployment `catalogo`.
2. Crie o Service `catalogo-externo`, do tipo NodePort, na porta de nó **30080**, para os mesmos pods.
3. O Service `busca` existe e não responde. Descubra por quê e conserte.
4. Grave em `~/cka/67/pods-catalogo.txt` os IPs dos pods que estão atrás do Service `catalogo`.

## Como testar de dentro do cluster
```bash
ambiente/cka ssh cka-control-plane          # o nó enxerga ClusterIP e NodePort
curl -s http://<ClusterIP>:8080
curl -s http://localhost:30080
```
Ou a partir de um pod descartável:
```bash
kubectl -n rede run t --rm -it --image=busybox:1.37 --restart=Never -- wget -qO- http://catalogo:8080
```

Corrigir: `ambiente/cka verificar 67`
