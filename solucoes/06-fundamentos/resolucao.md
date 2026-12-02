# Resolução do lab 06 — Fundamentos — namespaces, pods, labels e YAML

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 06
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/06-fundamentos/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 06`)

## Abertura (até 20 segundos)

"Resolução do lab 06. Crie um namespace e um pod de dois containers, filtre pods por label, anote e remova labels, e conserte um YAML que a API recusa."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 06`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Namespace estudo criado, com o label fase=inicio
2. Pod duplo em estudo, com os containers web (nginx) e aux (busybox), os dois rodando
3. Arquivo ~/cka/06/prod-back.txt com os nomes dos pods de base que são ambiente=prod E camada=back
4. Pods camada=front de base anotados com responsavel=time-a, e o pod p3 sem o label temporario
5. Pod consertado rodando em base, a partir do arquivo ~/cka/06/pod.yaml corrigido

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Namespace também recebe label: é assim que NetworkPolicy e outras regras escolhem namespaces."

```bash
kubectl create namespace estudo
kubectl label namespace estudo fase=inicio
```

### Passo 2

"kubectl run só cria pod de um container. Para dois: gera o YAML e acrescenta o segundo item da lista."

```bash
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: duplo
  namespace: estudo
spec:
  containers:
    - name: web
      image: nginx:1.27-alpine
    - name: aux
      image: busybox:1.37
      command: ["sleep", "360000"]
YAML
kubectl -n estudo wait --for=condition=Ready pod/duplo --timeout=120s
```

### Passo 3

"Seletor com vírgula = E. -o name devolve 'pod/p2'; custom-columns devolve só o nome."

```bash
kubectl -n base get pods -l ambiente=prod,camada=back --no-headers -o custom-columns=:.metadata.name > ~/cka/06/prod-back.txt
```

### Passo 4

"annotate e label aceitam seletor. Remover: o nome da chave seguido de um traço."

```bash
kubectl -n base annotate pods -l camada=front responsavel=time-a
kubectl -n base label pod p3 temporario-
```

### Passo 5

"Três erros no arquivo: apiVersion v2 (Pod é v1), 'containers' fora de spec (falta indentação) e 'imagem' no lugar de 'image'. O kubectl acusa um de cada vez."

```bash
cat > ~/cka/06/pod.yaml <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: consertado
  namespace: base
  labels:
    app: consertado
spec:
  containers:
    - name: app
      image: busybox:1.37
      command: ["sleep", "360000"]
YAML
kubectl apply -f ~/cka/06/pod.yaml
kubectl -n base wait --for=condition=Ready pod/consertado --timeout=120s
```

## Conferência

```bash
ambiente/cka verificar 06
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Namespace estudo criado, com o label fase=inicio** — kubectl create namespace estudo && kubectl label namespace estudo fase=inicio
- **Pod duplo em estudo, com os containers web (nginx) e aux (busybox), os dois rodando** — Gere o pod com kubectl run duplo --image=nginx:1.27-alpine --dry-run=client -o yaml, renomeie o container para web e acrescente o segundo item na lista containers (name aux, image busybox:1.37, command sleep).
- **Arquivo ~/cka/06/prod-back.txt com os nomes dos pods de base que são ambiente=prod E camada=back** — kubectl -n base get pods -l ambiente=prod,camada=back -o name (a vírgula é E)
- **Pods camada=front de base anotados com responsavel=time-a, e o pod p3 sem o label temporario** — kubectl -n base annotate pods -l camada=front responsavel=time-a ; kubectl -n base label pod p3 temporario-
- **Pod consertado rodando em base, a partir do arquivo ~/cka/06/pod.yaml corrigido** — kubectl apply -f mostra um erro por vez. São três: apiVersion, a indentação de containers e o nome de um campo.

## Antes de gravar
- [ ] `ambiente/cka lab 06` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 06` depois
