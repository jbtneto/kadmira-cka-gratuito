# Lab 20 — kubeadm: colocar um worker no cluster

**Cenário.** Este lab usa um cluster à parte, criado só para ele: `cka-kubeadm`.
O control plane (`cka-kubeadm-control-plane`) está no ar. O worker (`cka-kubeadm-worker`) tem o runtime,
o kubelet e o kubeadm instalados, mas não faz parte do cluster.

Use este kubeconfig durante o lab:
```bash
export KUBECONFIG=~/.kube/cka-kubeadm.config
kubectl get nodes
```
Entrar nos nós: `ambiente/cka ssh cka-kubeadm-control-plane` e `ambiente/cka ssh cka-kubeadm-worker`.

## Tarefas
1. Faça o nó `cka-kubeadm-worker` entrar no cluster e ficar `Ready`.
2. Dê a ele o label `node-role.kubernetes.io/worker`.
3. Grave em `~/cka/20/certificados.txt` a validade dos certificados do control plane.

## Observação sobre este ambiente
Os nós são containers, e algumas checagens de pré-requisito do kubeadm (swap, módulos do kernel) falham sem
motivo real. No `kubeadm join`, acrescente `--ignore-preflight-errors=all`. **Na prova, não use essa opção:**
lá os pré-requisitos precisam estar certos, e ler o erro do preflight faz parte da tarefa.

Ao terminar, volte ao cluster principal: `export KUBECONFIG=~/.kube/cka.config`

Corrigir: `ambiente/cka verificar 20`
