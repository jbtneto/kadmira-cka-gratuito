# Resolução do lab 71 — NetworkPolicy — fechar tudo e abrir só o necessário

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 71
- **Duração alvo**: 10 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/71-network-policy/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 71`)

## Abertura (até 20 segundos)

"Resolução do lab 71. O banco aceita conexão de qualquer pod do cluster. Feche o namespace, libere só a API e restrinja para onde a API pode sair."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 71`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Política negar-tudo em dados — nenhum pod do namespace aceita entrada por padrão
2. Só os pods papel=api de namespaces time=app chegam ao db na porta 80
3. A api só sai para o namespace dados (porta 80) e para o DNS

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
cat <<'YAML' | kubectl apply -f -
# 1) Negar por padrão: seleciona todos os pods do namespace e não lista nenhuma origem permitida.
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: negar-tudo, namespace: dados }
spec:
  podSelector: {}
  policyTypes: [Ingress]
---
# 2) Políticas se somam: esta abre uma exceção sobre a de cima.
#    namespaceSelector e podSelector no MESMO item da lista = E (pods api dentro de namespaces time=app).
#    Em itens separados seria OU (qualquer pod de time=app, ou pods papel=api do próprio namespace).
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: permitir-api, namespace: dados }
spec:
  podSelector:
    matchLabels: { app: db }
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector:
            matchLabels: { time: app }
          podSelector:
            matchLabels: { papel: api }
      ports:
        - { protocol: TCP, port: 80 }
---
# 3) Egress: quando um pod passa a ter política de saída, tudo o que não está listado é bloqueado, inclusive o DNS.
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: api-saida, namespace: app }
spec:
  podSelector:
    matchLabels: { papel: api }
  policyTypes: [Egress]
  egress:
    - to:
        - namespaceSelector:
            matchLabels: { kubernetes.io/metadata.name: dados }
      ports:
        - { protocol: TCP, port: 80 }
    - ports:
        - { protocol: UDP, port: 53 }
        - { protocol: TCP, port: 53 }
YAML
kubectl -n app exec api -- wget -qO- -T 3 http://db.dados
```

## Conferência

```bash
ambiente/cka verificar 71
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Política negar-tudo em dados — nenhum pod do namespace aceita entrada por padrão** — podSelector: {} e policyTypes: [Ingress], sem nenhuma regra de ingress.
- **Só os pods papel=api de namespaces time=app chegam ao db na porta 80** — Um único item em from, com namespaceSelector E podSelector juntos (mesmo traço). Dois traços separados viram OU.
- **A api só sai para o namespace dados (porta 80) e para o DNS** — Política de Egress em app para papel=api: uma regra para namespaceSelector de dados na porta 80 e outra liberando UDP e TCP 53. Sem a regra de DNS, o nome db.dados nem resolve.

## Antes de gravar
- [ ] `ambiente/cka lab 71` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 71` depois
