# Resolução do lab 28 — Certificados, usuários e kubeconfig

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 28
- **Duração alvo**: 10 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/28-kubeconfig-e-usuarios/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 28`)

## Abertura (até 20 segundos)

"Resolução do lab 28. Dê acesso ao cluster a uma pessoa nova — assine o certificado dela pela API, monte o kubeconfig e libere só o que ela precisa."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 28`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. CertificateSigningRequest bia criado e aprovado, com o certificado salvo em ~/cka/28/bia.crt
2. Arquivo ~/cka/28/bia.kubeconfig com o contexto bia@cka, usuária bia e namespace projetos
3. Com esse kubeconfig, bia lista pods em projetos e não enxerga os nós

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
d=~/cka/28
```

### Passo 2

"O pedido vai para a API dentro de um objeto CertificateSigningRequest, em base64 e numa linha só. (tr -d '\n' funciona no macOS e no Linux; no Linux também existe base64 -w0)"

```bash
cat <<YAML | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: bia
spec:
  request: $(base64 < "$d/bia.csr" | tr -d '\n')
  signerName: kubernetes.io/kube-apiserver-client
  usages:
    - client auth
YAML
```

### Passo 3

"Pedido criado fica Pending até um administrador aprovar. Aprovado, o certificado aparece em status."

```bash
kubectl certificate approve bia
kubectl get csr bia -o jsonpath='{.status.certificate}' | base64 -d > "$d/bia.crt"
openssl x509 -in "$d/bia.crt" -noout -subject -enddate
```

### Passo 4

"kubeconfig tem três partes: cluster (endereço + CA), usuário (credencial) e contexto (liga os dois)."

```bash
servidor="$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')"
kubectl config view --raw --minify -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d > "$d/ca.crt"
```

### Passo 5

"Se o seu kubeconfig aponta para um arquivo de CA em vez de trazer o conteúdo, copia o arquivo."

```bash
[ -s "$d/ca.crt" ] || cp "$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.certificate-authority}')" "$d/ca.crt"
k() { kubectl config --kubeconfig="$d/bia.kubeconfig" "$@"; }
k set-cluster cka --server="$servidor" --certificate-authority="$d/ca.crt" --embed-certs=true
k set-credentials bia --client-certificate="$d/bia.crt" --client-key="$d/bia.key" --embed-certs=true
k set-context bia@cka --cluster=cka --user=bia --namespace=projetos
k use-context bia@cka
```

### Passo 6

"Até aqui a Bia se autentica e recebe Forbidden em tudo. Falta o RBAC."

```bash
kubectl -n projetos create role le-pods --verb=get,list,watch --resource=pods
kubectl -n projetos create rolebinding bia-le-pods --role=le-pods --user=bia
kubectl --kubeconfig "$d/bia.kubeconfig" get pods
```

## Conferência

```bash
ambiente/cka verificar 28
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **CertificateSigningRequest bia criado e aprovado, com o certificado salvo em ~/cka/28/bia.crt** — Página 'Certificates and Certificate Signing Requests' da documentação: request é o .csr em base64 numa linha só, signerName kubernetes.io/kube-apiserver-client, usages [client auth]. Depois kubectl certificate approve bia.
- **Arquivo ~/cka/28/bia.kubeconfig com o contexto bia@cka, usuária bia e namespace projetos** — kubectl config --kubeconfig=ARQ set-cluster / set-credentials / set-context / use-context. O endereço e a CA do cluster saem de kubectl config view --raw.
- **Com esse kubeconfig, bia lista pods em projetos e não enxerga os nós** — Certificado válido só autentica. Falta autorizar: uma Role e um RoleBinding para a usuária bia no namespace projetos.

## Antes de gravar
- [ ] `ambiente/cka lab 28` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 28` depois
