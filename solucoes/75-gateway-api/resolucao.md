# Resolução do lab 75 — Gateway API — migrar um Ingress para Gateway e HTTPRoute

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 75
- **Duração alvo**: 10 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/75-gateway-api/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 75`)

## Abertura (até 20 segundos)

"Resolução do lab 75. Recrie com Gateway e HTTPRoute o roteamento que hoje é feito por um Ingress, confirme que funciona e aposente o Ingress."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 75`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Gateway portal-gw (classe traefik) com listener HTTP na porta 80, aceito e programado
2. HTTPRoute portal-rota entrega portal.exemplo.local na loja e /blog no blog
3. O Ingress portal foi removido e o tráfego continua funcionando

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Leia o Ingress antes: ele é a especificação do que precisa ser recriado."

```bash
kubectl -n portal get ingress portal -o yaml | grep -E 'host:|path:|name:|number:'
kubectl get gatewayclass
cat <<'YAML' | kubectl -n portal apply -f -
# O Gateway é a "porta de entrada": classe (qual controlador), porta e protocolo.
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: portal-gw
spec:
  gatewayClassName: traefik
  listeners:
    - name: http
      protocol: HTTP
      port: 80
---
# A HTTPRoute é o roteamento: a que Gateway se liga, para quais hosts e para quais backends.
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: portal-rota
spec:
  parentRefs:
    - name: portal-gw
  hostnames:
    - portal.exemplo.local
  rules:
    - matches:
        - path: { type: PathPrefix, value: /blog }
      backendRefs:
        - { name: blog, port: 80 }
    - matches:
        - path: { type: PathPrefix, value: / }
      backendRefs:
        - { name: loja, port: 80 }
YAML
```

### Passo 2

"Conferir as condições antes de desligar o caminho antigo."

```bash
kubectl -n portal wait --for=condition=Programmed gateway/portal-gw --timeout=120s
kubectl -n portal get httproute portal-rota -o jsonpath='{.status.parents[0].conditions[*].type}'; echo
```

### Passo 3

"Só agora o Ingress sai."

```bash
kubectl -n portal delete ingress portal
entrada portal.exemplo.local /
entrada portal.exemplo.local /blog
```

## Conferência

```bash
ambiente/cka verificar 75
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Gateway portal-gw (classe traefik) com listener HTTP na porta 80, aceito e programado** — kubectl get gatewayclass. Gateway: spec.gatewayClassName e listeners [{ name: http, protocol: HTTP, port: 80 }]. kubectl explain gateway.spec.listeners ajuda.
- **HTTPRoute portal-rota entrega portal.exemplo.local na loja e /blog no blog** — parentRefs: [{ name: portal-gw }], hostnames e duas rules com matches path PathPrefix e backendRefs (name + port).
- **O Ingress portal foi removido e o tráfego continua funcionando** — Só apague o Ingress depois de testar a rota. kubectl -n portal delete ingress portal

## Antes de gravar
- [ ] `ambiente/cka lab 75` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 75` depois
