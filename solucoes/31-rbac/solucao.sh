#!/usr/bin/env bash
# Solução comentada do lab 31.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=financeiro

# 1) SA + Role + RoleBinding, tudo imperativo. pods/log é um subrecurso: entra na lista de resources.
kubectl -n $ns create serviceaccount relatorios
kubectl -n $ns create role leitor-pods --verb=get,list,watch --resource=pods
# A Role acima daria watch e list também em pods/log se juntássemos tudo; para dar só get no log, uma segunda regra:
kubectl -n $ns patch role leitor-pods --type=json \
  -p='[{"op":"add","path":"/rules/-","value":{"apiGroups":[""],"resources":["pods/log"],"verbs":["get"]}}]'
kubectl -n $ns create rolebinding relatorios-leitor --role=leitor-pods --serviceaccount=$ns:relatorios

# 2) Nó é recurso de cluster: ClusterRole + ClusterRoleBinding. Usuário é só um nome no certificado ou no token.
kubectl create clusterrole visualiza-nos --verb=get,list --resource=nodes
kubectl create clusterrolebinding ana-nos --clusterrole=visualiza-nos --user=ana

# 3) Diagnóstico: o binding existe, a Role está certa, mas o subject aponta para a SA "coletor" do namespace default.
kubectl -n $ns get rolebinding coletor-le-config -o jsonpath='{.subjects}'; echo
#    subjects pode ser editado; aqui recriamos o binding, que é o caminho mais rápido e sem erro de digitação.
kubectl -n $ns delete rolebinding coletor-le-config
kubectl -n $ns create rolebinding coletor-le-config --role=le-config --serviceaccount=$ns:coletor

# Conferência do jeito que a prova permite: can-i com --as.
kubectl auth can-i list configmaps -n $ns --as=system:serviceaccount:$ns:coletor
