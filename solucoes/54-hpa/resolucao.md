# Resolução do lab 54 — Autoscaling com HPA

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 54
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/54-hpa/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 54`)

## Abertura (até 20 segundos)

"Resolução do lab 54. Um Deployment sob carga não escala. Dê a ele requests de CPU, crie um HPA e ajuste o comportamento de redução."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 54`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O container do calculo tem request de CPU de 50m e limite de 100m
2. HPA calculo com mínimo 2, máximo 6 e alvo de 50% de CPU
3. O HPA lê a métrica de CPU (não mostra unknown) e escalou acima do mínimo
4. Janela de estabilização de 30 segundos para reduzir réplicas

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Sem request, o HPA não tem como calcular 'porcentagem de CPU': a conta é uso / request."

```bash
kubectl -n pico set resources deploy/calculo --requests=cpu=50m --limits=cpu=100m
kubectl -n pico rollout status deploy/calculo --timeout=120s
```

### Passo 2

"HPA em YAML (autoscaling/v2), porque o behavior não existe no comando imperativo. Imperativo, só para a parte básica: kubectl autoscale deploy calculo --min=2 --max=6 --cpu-percent=50"

```bash
cat <<'YAML' | kubectl -n pico apply -f -
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: calculo
spec:
  scaleTargetRef: { apiVersion: apps/v1, kind: Deployment, name: calculo }
  minReplicas: 2
  maxReplicas: 6
  metrics:
    - type: Resource
      resource:
        name: cpu
        target: { type: Utilization, averageUtilization: 50 }
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 30
YAML
```

### Passo 3

"O uso é de 100m (o limite) para um request de 50m: 200%. O HPA sobe até o máximo."

```bash
kubectl -n pico get hpa calculo
```

## Conferência

```bash
ambiente/cka verificar 54
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O container do calculo tem request de CPU de 50m e limite de 100m** — kubectl -n pico set resources deploy/calculo --requests=cpu=50m --limits=cpu=100m
- **HPA calculo com mínimo 2, máximo 6 e alvo de 50% de CPU** — kubectl -n pico autoscale deploy calculo --min=2 --max=6 --cpu-percent=50 (ou --cpu=50% nas versões novas)
- **O HPA lê a métrica de CPU (não mostra unknown) e escalou acima do mínimo** — Sem request de CPU o HPA não calcula porcentagem. kubectl -n pico describe hpa calculo mostra o motivo.
- **Janela de estabilização de 30 segundos para reduzir réplicas** — spec.behavior.scaleDown.stabilizationWindowSeconds: 30 (kubectl edit hpa calculo ou kubectl patch).

## Antes de gravar
- [ ] `ambiente/cka lab 54` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 54` depois
