#!/usr/bin/env bash
# Solução comentada do lab 28.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
d="$home/28"

# 1) O pedido vai para a API dentro de um objeto CertificateSigningRequest, em base64 e numa linha só.
#    (tr -d '\n' funciona no macOS e no Linux; no Linux também existe base64 -w0)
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
#    Pedido criado fica Pending até um administrador aprovar. Aprovado, o certificado aparece em status.
kubectl certificate approve bia
espera 30 sh -c "kubectl get csr bia -o jsonpath='{.status.certificate}' | grep -q ."
kubectl get csr bia -o jsonpath='{.status.certificate}' | base64 -d > "$d/bia.crt"
openssl x509 -in "$d/bia.crt" -noout -subject -enddate

# 2) kubeconfig tem três partes: cluster (endereço + CA), usuário (credencial) e contexto (liga os dois).
servidor="$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')"
kubectl config view --raw --minify -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d > "$d/ca.crt"
#    Se o seu kubeconfig aponta para um arquivo de CA em vez de trazer o conteúdo, copia o arquivo.
[ -s "$d/ca.crt" ] || cp "$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.certificate-authority}')" "$d/ca.crt"
k() { kubectl config --kubeconfig="$d/bia.kubeconfig" "$@"; }
k set-cluster cka --server="$servidor" --certificate-authority="$d/ca.crt" --embed-certs=true
k set-credentials bia --client-certificate="$d/bia.crt" --client-key="$d/bia.key" --embed-certs=true
k set-context bia@cka --cluster=cka --user=bia --namespace=projetos
k use-context bia@cka

# 3) Até aqui a Bia se autentica e recebe Forbidden em tudo. Falta o RBAC.
kubectl -n projetos create role le-pods --verb=get,list,watch --resource=pods
kubectl -n projetos create rolebinding bia-le-pods --role=le-pods --user=bia
kubectl --kubeconfig "$d/bia.kubeconfig" get pods
