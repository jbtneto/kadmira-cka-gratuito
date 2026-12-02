# Lab 78 — PV e PVC

**Onde:** namespace `arquivo` (PV não tem namespace).

## Tarefas
1. Crie o PersistentVolume `pv-relatorios`: 1Gi, `ReadWriteOnce`, classe `manual`, política de retenção
   `Retain`, do tipo `hostPath` em `/mnt/dados/relatorios`.
2. Crie o PersistentVolumeClaim `pvc-relatorios`: 500Mi, `ReadWriteOnce`, classe `manual`.
   Ele deve ficar `Bound` no `pv-relatorios`.
3. Crie o pod `gerador` (imagem `busybox:1.37`) que monte o PVC em `/dados`, grave a data em
   `/dados/relatorio.txt` e continue rodando (`sleep 360000`).
4. O PVC `pvc-antigo` está `Pending` há dias. O volume `pv-antigo` foi criado para ele. Conserte.

## Para investigar
```bash
kubectl get pv
kubectl -n arquivo get pvc
kubectl -n arquivo describe pvc pvc-antigo | tail -5
```
Repare na coluna CAPACITY do `pvc-relatorios` depois de ligado: quanto ele recebeu?

Corrigir: `ambiente/cka verificar 78`
