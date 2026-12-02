# Lab 87 — Quando o kubectl não responde

**Cenário.**
```bash
kubectl get nodes
```
`The connection to the server ... was refused`. A API está fora do ar. Nenhum comando `kubectl` vai funcionar
até você consertar.

## Missão
Faça a API voltar. Há **dois** defeitos no kube-apiserver; o segundo só aparece depois de consertar o primeiro.

## Ferramentas (no nó: `ambiente/cka ssh cka-control-plane`)
```bash
crictl ps -a --name kube-apiserver          # o container existe? há quanto tempo morreu?
crictl logs <id> 2>&1 | tail -20            # por que morreu
journalctl -u kubelet --no-pager | tail -20 # se o container nem chega a ser criado
ls /etc/kubernetes/manifests/ /etc/kubernetes/pki/
```
- O manifesto é `/etc/kubernetes/manifests/kube-apiserver.yaml`. Faça uma cópia **fora** dessa pasta antes de editar.
- Compare com o que existe: em que porta o etcd escuta (`grep listen-client /etc/kubernetes/manifests/etcd.yaml`)?
  Que arquivos há em `/etc/kubernetes/pki/`?
- Depois de salvar, o kubelet recria o container. Pode levar um minuto. `crictl ps -a` mostra as tentativas.

Corrigir: `ambiente/cka verificar 87`
