# Resolução do lab 80 — Volume Released — recuperar os dados de um PV sem dono

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 80
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/80-reaproveitar-volume/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 80`)

## Abertura (até 20 segundos)

"Resolução do lab 80. Um PVC foi apagado e o PersistentVolume ficou em Released, com os dados dentro. Devolva o volume ao uso sem apagá-lo e ajuste a política de outro."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 80`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O PV pv-relatorios (o mesmo, sem recriar) está ligado ao PVC relatorios-novo
2. O pod leitor monta o PVC em /dados e enxerga o arquivo relatorio.txt original
3. O PV pv-temp tem a política de retenção Delete

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Released: o PV ainda aponta para o PVC antigo (claimRef com o UID dele). Nenhum PVC novo casa."

```bash
kubectl get pv pv-relatorios -o jsonpath='{.status.phase} {.spec.claimRef.name} {.spec.claimRef.uid}{"\n"}'
```

### Passo 2

"Tirar o claimRef devolve o PV para Available. Os dados não são tocados."

```bash
kubectl patch pv pv-relatorios --type=json -p='[{"op":"remove","path":"/spec/claimRef"}]'
kubectl get pv pv-relatorios
```

### Passo 3

"PVC novo apontando para o volume pelo nome: volumeName garante que é este PV, e não outro compatível."

```bash
cat <<'YAML' | kubectl -n arquivo apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: relatorios-novo }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: arquivo
  volumeName: pv-relatorios
  resources: { requests: { storage: 1Gi } }
YAML
```

### Passo 4

"O pod. O PV tem nodeAffinity, então o scheduler coloca o pod no nó onde os dados estão."

```bash
cat <<YAML | kubectl -n arquivo apply -f -
apiVersion: v1
kind: Pod
metadata: { name: leitor }
spec:
  containers:
    - name: leitor
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      volumeMounts: [{ name: dados, mountPath: /dados }]
  volumes:
    - name: dados
      persistentVolumeClaim: { claimName: relatorios-novo }
YAML
kubectl -n arquivo wait --for=condition=Ready pod/leitor --timeout=120s
kubectl -n arquivo exec leitor -- cat /dados/relatorio.txt
```

### Passo 5

"A política de retenção é o único campo de PV que se troca à vontade."

```bash
kubectl patch pv pv-temp -p '{"spec":{"persistentVolumeReclaimPolicy":"Delete"}}'
kubectl get pv
```

## Conferência

```bash
ambiente/cka verificar 80
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O PV pv-relatorios (o mesmo, sem recriar) está ligado ao PVC relatorios-novo** — PV em Released guarda o claimRef do PVC antigo. Remova: kubectl patch pv pv-relatorios --type=json -p='[{"op":"remove","path":"/spec/claimRef"}]'. Depois crie o PVC com volumeName: pv-relatorios e a mesma storageClassName.
- **O pod leitor monta o PVC em /dados e enxerga o arquivo relatorio.txt original** — Pod com volumes[].persistentVolumeClaim.claimName: relatorios-novo. O PV tem nodeAffinity: o scheduler leva o pod para o nó certo sozinho.
- **O PV pv-temp tem a política de retenção Delete** — kubectl patch pv pv-temp -p '{"spec":{"persistentVolumeReclaimPolicy":"Delete"}}'

## Antes de gravar
- [ ] `ambiente/cka lab 80` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 80` depois
