# Lab 79 — StorageClass e provisionamento dinâmico

**Onde:** namespace `cofre`. Arquivos em `~/cka/79/`.

## Tarefas
1. Crie a StorageClass `rapido` com o **mesmo provisionador** da classe que o cluster já tem, e com:
   política de retenção `Retain`, modo de ligação `WaitForFirstConsumer` e expansão de volume permitida.
2. Torne `rapido` a classe **padrão** do cluster. Só pode haver uma.
3. Crie o PVC `cofre-dados` (200Mi, `ReadWriteOnce`) **sem informar classe**, e o pod `cofre`
   (imagem `busybox:1.37`, comando `sleep 360000`) montando esse PVC em `/cofre`.
4. Grave em `~/cka/79/pv.txt` o nome do PV que foi criado para o PVC.

## Para observar
```bash
kubectl get sc
kubectl -n cofre get pvc -w        # Pending até o pod aparecer: é o WaitForFirstConsumer
kubectl get pv
```

Corrigir: `ambiente/cka verificar 79`
