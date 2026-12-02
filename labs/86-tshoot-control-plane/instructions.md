# Lab 86 — Troubleshooting do control plane

**Cenário.** A API responde, mas o cluster parou de reagir:

```bash
kubectl -n comando get pods        # o pod agendado não sai de Pending
kubectl -n comando get deploy      # o escala foi para 3 réplicas e continua com 1
```

## Missão
1. Descubra por que pods novos não são agendados e conserte.
2. Descubra por que o Deployment não cria as réplicas que faltam e conserte.

## Pistas
- Quem decide em que nó um pod roda? Quem cria os pods de um Deployment?
- `kubectl -n kube-system get pods` mostra o estado dos componentes.
- Eles são static pods. Os manifestos ficam no nó do control plane, em `/etc/kubernetes/manifests/`.
- Se o `kubectl logs` não ajudar, entre no nó: `crictl ps -a` e `crictl logs <id>`.
- Depois de salvar o manifesto, o kubelet recria o pod sozinho. Espere até um minuto.

Corrigir: `ambiente/cka verificar 86`
