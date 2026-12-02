# Lab 80 — Volume Released

**Cenário.** Alguém apagou o PVC `relatorios` do namespace `arquivo`. O PersistentVolume `pv-relatorios`
tinha política `Retain`: os dados continuam lá, mas o volume está em `Released` e nenhum PVC novo consegue
usá-lo.

## Tarefas
1. Faça o PV `pv-relatorios` voltar a ser usável **sem apagá-lo** e ligue-o ao PVC novo `relatorios-novo`
   (namespace `arquivo`, 1Gi, `ReadWriteOnce`, classe `arquivo`).
2. Crie o pod `leitor` (imagem `busybox:1.37`, comando `sleep 360000`) montando esse PVC em `/dados`.
   O arquivo `/dados/relatorio.txt` precisa aparecer com o conteúdo original.
3. O PV `pv-temp` guarda dados descartáveis: troque a política de retenção dele para `Delete`.

## Como investigar
```bash
kubectl get pv
kubectl get pv pv-relatorios -o yaml | grep -A8 claimRef
kubectl -n arquivo describe pvc relatorios-novo
```

Corrigir: `ambiente/cka verificar 80`
