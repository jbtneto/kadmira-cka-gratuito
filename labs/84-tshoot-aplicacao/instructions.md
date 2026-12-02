# Lab 84 — Troubleshooting de aplicações

**Cenário.** Uma entrega feita às pressas deixou o namespace `pane` fora do ar. São três Deployments
(`front`, `api`, `fila`) e um Service (`front`). Cada um tem um defeito diferente.

## Missão
Deixe tudo funcionando:
1. `front` com 2 réplicas prontas.
2. `api` pronta, **mantendo** o volume persistente que ela usa.
3. `fila` pronta e sem reiniciar.
4. O Service `front` respondendo.

## Método (o mesmo da prova)
```bash
kubectl -n pane get pods                      # 1. qual é o STATUS?
kubectl -n pane describe pod <pod> | tail -12 # 2. o que dizem os eventos?
kubectl -n pane logs <pod> [--previous]       # 3. o que a aplicação disse antes de morrer?
kubectl -n pane get svc,endpointslices        # 4. o Service tem para quem entregar?
```
Cada STATUS aponta para um lugar: `ImagePullBackOff` é imagem, `Pending` é agendamento ou volume,
`CrashLoopBackOff` é a aplicação.

Corrigir: `ambiente/cka verificar 84`
