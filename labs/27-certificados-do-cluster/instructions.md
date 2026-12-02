# Lab 27 — Certificados do cluster

**Cenário.** Auditoria: o time quer saber quando os certificados vencem e quem os emitiu. Nada está quebrado.

Use os nós (`ambiente/cka ssh cka-control-plane`, `ambiente/cka ssh cka-worker`) e grave as respostas em
`~/cka/27/` na sua máquina.

## Tarefas
1. `validade.txt`: a data de expiração do certificado de **servidor** do kube-apiserver.
2. `sans.txt`: os nomes alternativos (Subject Alternative Name) desse mesmo certificado.
3. `emissor-kubelet.txt`: o emissor do certificado de **cliente** do kubelet do nó `cka-worker`.
4. `ca-etcd.txt`: só o caminho do arquivo de CA que o etcd usa para validar os clientes.

## Dicas de caminho
Não decore: os caminhos estão nos manifestos de `/etc/kubernetes/manifests` e na pasta `/var/lib/kubelet/pki`.
Se o nó não tiver `openssl`, copie o certificado (`docker cp` ou `cat`) e leia na sua máquina.

Corrigir: `ambiente/cka verificar 27`
