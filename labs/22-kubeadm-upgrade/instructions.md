# Lab 22 — kubeadm: atualizar o cluster

**Cenário.** O cluster `cka-kubeadm` (um control plane e um worker) roda Kubernetes **v1.36**.
Atualize para a **v1.37**. A aplicação `loja` (namespace `loja`) deve continuar disponível no fim.

```bash
export KUBECONFIG=~/.kube/cka-kubeadm.config
kubectl get nodes
```
Entrar nos nós: `ambiente/cka ssh cka-kubeadm-control-plane` e `ambiente/cka ssh cka-kubeadm-worker`.

## Tarefas
1. Atualize o **control plane** para a v1.37: `kubeadm`, componentes do control plane, `kubelet` e `kubectl`.
2. Atualize o **worker** para a v1.37.
3. Deixe os dois nós `Ready` e aceitando pods.

## O que a prova espera que você saiba
- A ordem: control plane primeiro, workers depois; sempre uma versão menor por vez.
- O repositório de pacotes é por versão menor. Está em `/etc/apt/sources.list.d/kubernetes.list`
  apontando para a v1.36: é preciso trocar para a v1.37 antes do `apt-get update`.
- `kubeadm upgrade plan` mostra para qual versão dá para ir. `apply` no primeiro control plane, `node` nos outros nós.
- `drain` antes de mexer no kubelet; `uncordon` depois.
- A página da documentação é "Upgrading kubeadm clusters". Abra-a: ninguém decora isso.

## Observação sobre este ambiente
Os nós são containers. Se o `kubeadm upgrade` reclamar de pré-requisitos (swap, módulos do kernel), acrescente
`--ignore-preflight-errors=all`. Na prova, não use essa opção.
Faça `drain` e `uncordon` a partir do seu terminal, com o KUBECONFIG acima. De dentro do nó do control plane
também funciona: `export KUBECONFIG=/etc/kubernetes/admin.conf`.

Ao terminar: `export KUBECONFIG=~/.kube/cka.config`

Corrigir: `ambiente/cka verificar 22`
