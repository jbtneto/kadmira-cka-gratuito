# Resolução do lab 31 — RBAC — quem pode fazer o quê

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 31
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/31-rbac/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 31`)

## Abertura (até 20 segundos)

"Resolução do lab 31. Crie ServiceAccount, Role, ClusterRole e bindings com o mínimo de permissão, e conserte um binding que não funciona."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 31`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. A ServiceAccount relatorios lê pods e logs em financeiro, e nada além disso
2. A usuária ana lista nós do cluster, sem poder alterá-los
3. A ServiceAccount coletor consegue listar ConfigMaps em financeiro

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"SA + Role + RoleBinding, tudo imperativo. pods/log é um subrecurso: entra na lista de resources."

```bash
kubectl -n financeiro create serviceaccount relatorios
kubectl -n financeiro create role leitor-pods --verb=get,list,watch --resource=pods
```

### Passo 2

"A Role acima daria watch e list também em pods/log se juntássemos tudo; para dar só get no log, uma segunda regra:"

```bash
kubectl -n financeiro patch role leitor-pods --type=json \
  -p='[{"op":"add","path":"/rules/-","value":{"apiGroups":[""],"resources":["pods/log"],"verbs":["get"]}}]'
kubectl -n financeiro create rolebinding relatorios-leitor --role=leitor-pods --serviceaccount=financeiro:relatorios
```

### Passo 3

"Nó é recurso de cluster: ClusterRole + ClusterRoleBinding. Usuário é só um nome no certificado ou no token."

```bash
kubectl create clusterrole visualiza-nos --verb=get,list --resource=nodes
kubectl create clusterrolebinding ana-nos --clusterrole=visualiza-nos --user=ana
```

### Passo 4

"Diagnóstico: o binding existe, a Role está certa, mas o subject aponta para a SA 'coletor' do namespace default."

```bash
kubectl -n financeiro get rolebinding coletor-le-config -o jsonpath='{.subjects}'; echo
```

### Passo 5

"subjects pode ser editado; aqui recriamos o binding, que é o caminho mais rápido e sem erro de digitação."

```bash
kubectl -n financeiro delete rolebinding coletor-le-config
kubectl -n financeiro create rolebinding coletor-le-config --role=le-config --serviceaccount=financeiro:coletor
```

### Passo 6

"Conferência do jeito que a prova permite: can-i com --as."

```bash
kubectl auth can-i list configmaps -n financeiro --as=system:serviceaccount:financeiro:coletor
```

## Conferência

```bash
ambiente/cka verificar 31
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **A ServiceAccount relatorios lê pods e logs em financeiro, e nada além disso** — kubectl create role leitor-pods --verb=get,list,watch --resource=pods,pods/log e kubectl create rolebinding ... --serviceaccount=financeiro:relatorios
- **A usuária ana lista nós do cluster, sem poder alterá-los** — Nó não tem namespace: precisa de ClusterRole e ClusterRoleBinding. kubectl create clusterrolebinding ana-nos --clusterrole=visualiza-nos --user=ana
- **A ServiceAccount coletor consegue listar ConfigMaps em financeiro** — Olhe os subjects do RoleBinding coletor-le-config: de qual namespace é a ServiceAccount citada? O caminho mais rápido é apagar e recriar o binding.

## Antes de gravar
- [ ] `ambiente/cka lab 31` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 31` depois
