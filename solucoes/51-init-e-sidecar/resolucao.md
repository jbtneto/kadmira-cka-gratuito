# Resolução do lab 51 — Pods com mais de um container — init containers e sidecars

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 51
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/51-init-e-sidecar/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 51`)

## Abertura (até 20 segundos)

"Resolução do lab 51. Prepare conteúdo com um init container, acrescente um sidecar que expõe um log escrito em arquivo e destrave um pod que não sai da fase de inicialização."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 51`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Pod site — um init container grava a página e o nginx a serve
2. O Deployment app ganhou o container leitor, e kubectl logs -c leitor mostra o log da aplicação
3. O pod espera-banco saiu de Init e está Running

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"O init container roda até o fim ANTES do container principal. Os dois enxergam o mesmo emptyDir."

```bash
cat <<'YAML' | kubectl -n esteira apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: site
spec:
  initContainers:
    - name: preparo
      image: busybox:1.37
      command: ["sh", "-c", "echo 'pronto em '$(date) > /work/index.html"]
      volumeMounts:
        - { name: pagina, mountPath: /work }
  containers:
    - name: nginx
      image: nginx:1.27-alpine
      volumeMounts:
        - { name: pagina, mountPath: /usr/share/nginx/html }
  volumes:
    - name: pagina
      emptyDir: {}
YAML
kubectl -n esteira wait --for=condition=Ready pod/site --timeout=120s
```

### Passo 2

"Sidecar: mais um item na lista containers, montando o mesmo volume. tail -F segue o arquivo."

```bash
kubectl -n esteira patch deploy app --type=json -p='[{"op":"add","path":"/spec/template/spec/containers/-","value":
  {"name":"leitor","image":"busybox:1.37","command":["sh","-c","tail -n+1 -F /var/log/app/app.log"],
   "volumeMounts":[{"name":"logs","mountPath":"/var/log/app"}]}}]'
kubectl -n esteira rollout status deploy/app --timeout=120s
kubectl -n esteira logs deploy/app -c leitor --tail=3
```

### Passo 3

"O log do init container diz o que falta: o nome 'banco' não resolve. Um Service com esse nome basta (o nome DNS de um Service existe mesmo que ele ainda não tenha pods atrás)."

```bash
kubectl -n esteira logs espera-banco -c aguarda --tail=2
kubectl -n esteira create service clusterip banco --tcp=5432:5432
kubectl -n esteira wait --for=condition=Ready pod/espera-banco --timeout=120s
```

## Conferência

```bash
ambiente/cka verificar 51
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Pod site — um init container grava a página e o nginx a serve** — initContainers: [{ name: preparo, image: busybox:1.37, command: [sh, -c, 'echo pronto > /work/index.html'], volumeMounts ... }] com um emptyDir montado em /work no init e em /usr/share/nginx/html no nginx.
- **O Deployment app ganhou o container leitor, e kubectl logs -c leitor mostra o log da aplicação** — Acrescente à lista containers: name leitor, image busybox:1.37, command [sh, -c, 'tail -n+1 -F /var/log/app/app.log'], montando o mesmo volume logs em /var/log/app.
- **O pod espera-banco saiu de Init e está Running** — kubectl -n esteira logs espera-banco -c aguarda mostra o que ele espera: o nome banco resolver. Crie um Service chamado banco no namespace.

## Antes de gravar
- [ ] `ambiente/cka lab 51` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 51` depois
