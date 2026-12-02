# Resolução do lab 67 — Services — ClusterIP, NodePort e endpoints

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 67
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/67-services/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 67`)

## Abertura (até 20 segundos)

"Resolução do lab 67. Exponha uma aplicação dentro e fora do cluster, conserte um Service que não responde e descubra quem está atrás dele."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 67`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Service catalogo (ClusterIP) responde na porta 8080 e entrega nos pods na porta 80
2. Service catalogo-externo (NodePort 30080) responde em qualquer nó
3. O Service busca voltou a responder
4. Arquivo ~/cka/67/pods-catalogo.txt com os IPs dos pods atrás do Service catalogo

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"expose copia o seletor do Deployment. --port é a porta do Service; --target-port é a do container."

```bash
kubectl -n rede expose deploy catalogo --port=8080 --target-port=80
```

### Passo 2

"NodePort com porta fixa. O expose não tem flag para nodePort: o caminho é gerar o YAML (kubectl expose ... --type=NodePort --dry-run=client -o yaml), acrescentar nodePort: 30080 e aplicar. Alternativa imperativa: kubectl create service nodeport catalogo-externo --tcp=80:80 --node-port=30080, mas ela usa o seletor app=catalogo-externo, que precisa ser corrigido depois."

```bash
cat > ~/cka/67/np.yaml <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: catalogo-externo
spec:
  type: NodePort
  selector:
    app: catalogo
  ports:
    - port: 80
      targetPort: 80
      nodePort: 30080
YAML
kubectl -n rede apply -f ~/cka/67/np.yaml
rm -f ~/cka/67/np.yaml
```

### Passo 3

"Os endpoints do busca existem (seletor certo, pods prontos), mas apontam para a porta 8080. O container escuta na 80. Corrige o targetPort."

```bash
kubectl -n rede get endpointslices -l kubernetes.io/service-name=busca -o jsonpath='{.items[*].ports}'; echo
kubectl -n rede patch svc busca --type=json -p='[{"op":"replace","path":"/spec/ports/0/targetPort","value":80}]'
```

### Passo 4

"Quem está atrás do Service: os endereços do EndpointSlice."

```bash
kubectl -n rede get endpointslices -l kubernetes.io/service-name=catalogo \
  -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{"\n"}{end}' > ~/cka/67/pods-catalogo.txt
cat ~/cka/67/pods-catalogo.txt
```

## Conferência

```bash
ambiente/cka verificar 67
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Service catalogo (ClusterIP) responde na porta 8080 e entrega nos pods na porta 80** — kubectl -n rede expose deploy catalogo --port=8080 --target-port=80
- **Service catalogo-externo (NodePort 30080) responde em qualquer nó** — kubectl expose não define o nodePort: gere o YAML com --dry-run=client -o yaml, acrescente nodePort: 30080 e aplique. Ou kubectl create service nodeport --node-port.
- **O Service busca voltou a responder** — Os endpoints existem, mas olhe a porta deles: kubectl -n rede get endpointslices e compare o targetPort com a porta em que o container escuta.
- **Arquivo ~/cka/67/pods-catalogo.txt com os IPs dos pods atrás do Service catalogo** — kubectl -n rede get endpointslices -l kubernetes.io/service-name=catalogo -o jsonpath='{.items[*].endpoints[*].addresses[*]}'

## Antes de gravar
- [ ] `ambiente/cka lab 67` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 67` depois
