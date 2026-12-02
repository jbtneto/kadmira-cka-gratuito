# Resolução do lab 79 — StorageClass e provisionamento dinâmico

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 79
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/79-storageclass/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 79`)

## Abertura (até 20 segundos)

"Resolução do lab 79. Crie uma StorageClass, torne-a a padrão do cluster e veja um PVC ganhar um volume sem ninguém criar o PV."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 79`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. StorageClass rapido — mesmo provisionador da classe atual, Retain, WaitForFirstConsumer, expansão permitida
2. rapido é a única StorageClass padrão do cluster
3. PVC cofre-dados (200Mi, sem classe declarada) ligado a um volume criado sob demanda, usado pelo pod cofre
4. Arquivo ~/cka/79/pv.txt com o nome do PV criado, que tem política Retain

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Descobrir o provisionador da classe existente e criar a nova. Os campos ficam na raiz (não há spec)."

```bash
antiga="$(kubectl get sc -o jsonpath='{range .items[?(@.metadata.annotations.storageclass\.kubernetes\.io/is-default-class=="true")]}{.metadata.name}{end}')"
prov="$(kubectl get sc "$antiga" -o jsonpath='{.provisioner}')"
cat <<YAML | kubectl apply -f -
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: rapido
provisioner: $prov
reclaimPolicy: Retain
volumeBindingMode: WaitForFirstConsumer
allowVolumeExpansion: true
YAML
```

### Passo 2

"Classe padrão é só uma anotação. Tire da antiga e ponha na nova."

```bash
kubectl annotate sc "$antiga" storageclass.kubernetes.io/is-default-class=false --overwrite
kubectl annotate sc rapido storageclass.kubernetes.io/is-default-class=true --overwrite
```

### Passo 3

"PVC sem storageClassName: o cluster preenche com a classe padrão no momento da criação."

```bash
cat <<'YAML' | kubectl -n cofre apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: cofre-dados
spec:
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 200Mi
---
apiVersion: v1
kind: Pod
metadata:
  name: cofre
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: cofre
      image: busybox:1.37
      command: ["sleep", "360000"]
      volumeMounts:
        - { name: dados, mountPath: /cofre }
  volumes:
    - name: dados
      persistentVolumeClaim: { claimName: cofre-dados }
YAML
kubectl -n cofre wait --for=condition=Ready pod/cofre --timeout=180s
```

### Passo 4

"O PV nasceu sozinho, com a política da classe."

```bash
kubectl -n cofre get pvc cofre-dados -o jsonpath='{.spec.volumeName}' > ~/cka/79/pv.txt
kubectl get pv "$(cat ~/cka/79/pv.txt)"
```

## Conferência

```bash
ambiente/cka verificar 79
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **StorageClass rapido — mesmo provisionador da classe atual, Retain, WaitForFirstConsumer, expansão permitida** — kubectl get sc -o yaml mostra o provisioner em uso. reclaimPolicy, volumeBindingMode e allowVolumeExpansion ficam na raiz do objeto, não em spec.
- **rapido é a única StorageClass padrão do cluster** — Anotação storageclass.kubernetes.io/is-default-class: 'true' na nova e 'false' na antiga (kubectl patch sc ... ou kubectl annotate --overwrite).
- **PVC cofre-dados (200Mi, sem classe declarada) ligado a um volume criado sob demanda, usado pelo pod cofre** — Com WaitForFirstConsumer o PVC fica Pending até um pod usar: isso é esperado. Crie o pod.
- **Arquivo ~/cka/79/pv.txt com o nome do PV criado, que tem política Retain** — kubectl -n cofre get pvc cofre-dados -o jsonpath='{.spec.volumeName}' > ~/cka/79/pv.txt

## Antes de gravar
- [ ] `ambiente/cka lab 79` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 79` depois
