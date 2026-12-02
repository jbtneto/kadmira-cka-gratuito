# Lab 55 — Redimensionar um pod sem recriá-lo

**Cenário.** No namespace `tamanho` há dois pods soltos, sem Deployment: `api` e `cache`. Apagar qualquer um
deles derruba o serviço. O lab confere que os pods são os mesmos do início.

## Tarefas
1. Pod `api`: CPU pedida de `100m` para `200m` e limite de `200m` para `400m`. O container não pode reiniciar.
2. Pod `cache`: limite de memória de `64Mi` para `128Mi`. Observe o que acontece com o container e descubra
   no YAML do pod por quê.

## Como acompanhar
```bash
kubectl -n tamanho get pod api -o jsonpath='{.status.containerStatuses[0].resources}'
kubectl -n tamanho get pod cache -o jsonpath='{.spec.containers[0].resizePolicy}'
kubectl -n tamanho get pods            # coluna RESTARTS
kubectl -n tamanho describe pod api | grep -i -A3 resize
```
Precisa de Kubernetes 1.33 ou mais novo e de um `kubectl` 1.32 ou mais novo (`--subresource resize`).

Corrigir: `ambiente/cka verificar 55`
