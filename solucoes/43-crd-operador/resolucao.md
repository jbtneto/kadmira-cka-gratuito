# Resolução do lab 43 — CRDs e operadores — cert-manager

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 43
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/43-crd-operador/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 43`)

## Abertura (até 20 segundos)

"Resolução do lab 43. Investigue os CRDs de um operador instalado, leia a documentação deles pelo kubectl e crie recursos customizados que o operador transforma em um Secret TLS."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 43`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Arquivo ~/cka/43/crds.txt com os CRDs do grupo cert-manager.io
2. Arquivo ~/cka/43/subject.txt com a documentação de spec.subject do Certificate
3. ClusterIssuer interno, autoassinado, com a condição Ready
4. Certificate site-tls em site, emitido pelo interno, gerando o Secret site-tls

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"CRD é um recurso como outro qualquer. -o name facilita filtrar."

```bash
kubectl get crd -o name | grep 'cert-manager\.io$' > ~/cka/43/crds.txt
```

### Passo 2

"kubectl explain funciona para CRDs: a documentação vem do schema OpenAPI do próprio CRD."

```bash
kubectl explain certificate.spec.subject > ~/cka/43/subject.txt
```

### Passo 3

"Sem a documentação do site à mão, o caminho é explain + um YAML mínimo."

```bash
cat <<'YAML' | kubectl apply -f -
apiVersion: cert-manager.io/v1
kind: ClusterIssuer            # escopo de cluster: sem namespace
metadata:
  name: interno
spec:
  selfSigned: {}
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: site-tls
  namespace: site
spec:
  secretName: site-tls         # onde o operador grava a chave e o certificado
  dnsNames:
    - site.exemplo.local
  issuerRef:
    name: interno
    kind: ClusterIssuer        # o padrão é Issuer (do namespace); aqui precisa dizer que é ClusterIssuer
YAML
```

### Passo 4

"O operador reconcilia: Certificate -> CertificateRequest -> Secret."

```bash
kubectl -n site wait --for=condition=Ready certificate/site-tls --timeout=120s
kubectl -n site get certificate,certificaterequest,secret
```

## Conferência

```bash
ambiente/cka verificar 43
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Arquivo ~/cka/43/crds.txt com os CRDs do grupo cert-manager.io** — kubectl get crd -o name | grep cert-manager.io > ~/cka/43/crds.txt
- **Arquivo ~/cka/43/subject.txt com a documentação de spec.subject do Certificate** — kubectl explain certificate.spec.subject > ~/cka/43/subject.txt
- **ClusterIssuer interno, autoassinado, com a condição Ready** — kind: ClusterIssuer, apiVersion: cert-manager.io/v1, spec: { selfSigned: {} }
- **Certificate site-tls em site, emitido pelo interno, gerando o Secret site-tls** — spec.secretName, spec.dnsNames e spec.issuerRef (name: interno, kind: ClusterIssuer). Veja kubectl explain certificate.spec.

## Antes de gravar
- [ ] `ambiente/cka lab 43` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 43` depois
