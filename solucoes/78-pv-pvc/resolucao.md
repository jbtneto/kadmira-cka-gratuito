# Resolução do lab 78 — PersistentVolume e PersistentVolumeClaim

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 78
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/78-pv-pvc/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 78`)

## Abertura (até 20 segundos)

"Resolução do lab 78. Crie um PV e um PVC que se encaixem, use o volume num pod e descubra por que outro PVC nunca sai de Pending."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 78`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. PV pv-relatorios — 1Gi, ReadWriteOnce, classe manual, política Retain, hostPath /mnt/dados/relatorios
2. PVC pvc-relatorios (500Mi, ReadWriteOnce, classe manual) ligado ao pv-relatorios
3. Pod gerador usa o PVC em /dados e gravou /dados/relatorio.txt
4. O PVC pvc-antigo está Bound no pv-antigo

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
cat <<'YAML' | kubectl apply -f -
# 1) PV: recurso de cluster. Retain = quando o PVC for apagado, os dados e o PV ficam (estado Released).
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-relatorios
spec:
  capacity:
    storage: 1Gi
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  persistentVolumeReclaimPolicy: Retain
  hostPath:
    path: /mnt/dados/relatorios
---
# 2) PVC: pede 500Mi e recebe o volume inteiro de 1Gi (o PV não é dividido).
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: pvc-relatorios
  namespace: arquivo
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  resources:
    requests:
      storage: 500Mi
---
# 3) O pod referencia o PVC pelo nome; nunca o PV.
apiVersion: v1
kind: Pod
metadata:
  name: gerador
  namespace: arquivo
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: gerador
      image: busybox:1.37
      command: ["sh", "-c", "date > /dados/relatorio.txt; sleep 360000"]
      volumeMounts:
        - name: dados
          mountPath: /dados
  volumes:
    - name: dados
      persistentVolumeClaim:
        claimName: pvc-relatorios
YAML
kubectl -n arquivo wait --for=condition=Ready pod/gerador --timeout=120s
```

### Passo 2

"O pvc-antigo pede 5Gi e ReadWriteMany; o pv-antigo oferece 2Gi e ReadWriteOnce. Nunca vão casar. Tamanho só pode aumentar (e só com classe que permita) e accessModes é imutável: apagar e recriar."

```bash
kubectl -n arquivo delete pvc pvc-antigo
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: pvc-antigo
  namespace: arquivo
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  volumeName: pv-antigo
  resources:
    requests:
      storage: 2Gi
YAML
kubectl get pv; kubectl -n arquivo get pvc
```

## Conferência

```bash
ambiente/cka verificar 78
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **PV pv-relatorios — 1Gi, ReadWriteOnce, classe manual, política Retain, hostPath /mnt/dados/relatorios** — Não existe kubectl create pv. Copie o exemplo da documentação (busque por 'persistent volume hostPath') e ajuste capacity, accessModes, storageClassName e persistentVolumeReclaimPolicy.
- **PVC pvc-relatorios (500Mi, ReadWriteOnce, classe manual) ligado ao pv-relatorios** — O PVC casa com um PV de mesma classe, modo de acesso compatível e capacidade maior ou igual ao pedido.
- **Pod gerador usa o PVC em /dados e gravou /dados/relatorio.txt** — volumes: - name: dados, persistentVolumeClaim: { claimName: pvc-relatorios } e volumeMounts com mountPath /dados.
- **O PVC pvc-antigo está Bound no pv-antigo** — kubectl -n arquivo describe pvc pvc-antigo e kubectl get pv pv-antigo: compare tamanho e modo de acesso. Quase nada num PVC pode ser editado: apague e recrie.

## Antes de gravar
- [ ] `ambiente/cka lab 78` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 78` depois
