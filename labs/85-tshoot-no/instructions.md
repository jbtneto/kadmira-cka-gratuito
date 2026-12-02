# Lab 85 — Troubleshooting de nós

**Cenário.** Segunda-feira, depois de uma janela de manutenção no fim de semana:

```bash
kubectl get nodes
kubectl -n plantao get pods -o wide
```

Um worker está `NotReady`, o outro não recebe pods, e o Deployment `ronda` está incompleto.

## Missão
1. Faça o nó `cka-worker` voltar a `Ready`. O kubelet deve ficar **ativo e habilitado** (sobe sozinho no boot).
2. Faça o nó `cka-worker2` voltar a aceitar pods.
3. Confirme que o `ronda` chegou a 4 réplicas prontas.

## Ferramentas (dentro do nó: `ambiente/cka ssh cka-worker`)
```bash
systemctl status kubelet
journalctl -u kubelet --no-pager | tail -30
cat /var/lib/kubelet/config.yaml
ls /etc/kubernetes/pki/
```
Leia o erro do journal até o fim: ele diz o nome do arquivo que o kubelet não achou.

Corrigir: `ambiente/cka verificar 85`
