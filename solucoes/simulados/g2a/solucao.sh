#!/usr/bin/env bash
# Solução comentada do mock exam g2a. Ordem: primeiro o que conserta o cluster, por último o que reinicia o kube-apiserver.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -euo pipefail
P=g2a
. "$(dirname "$0")/../../../ambiente/lib.sh"
. "$(dirname "$0")/../../../simulados/comum.sh"


# ---------- T01 (12%) O kube-scheduler volta e o pod agendado sai de Pending
# O pod novo fica Pending sem evento nenhum: sinal de que ninguém está agendando. O scheduler está em CrashLoop.
kubectl -n kube-system logs "kube-scheduler-$CP" --tail=3 || true
#   O log reclama de .../scheduler-novo.conf. O arquivo que existe é scheduler.conf.
no "$CP" sed -i 's#scheduler-novo\.conf#scheduler.conf#' $MAN/kube-scheduler.yaml
espera 240 m_de_pe kube-scheduler
kubectl -n g2a-agenda wait --for=condition=Ready pod/agendado --timeout=180s

# ---------- T02 (12%) Deployment relatorio com as réplicas prontas
# CreateContainerConfigError: "configmap relatorio-config not found". O que existe é relatorio-conf.
kubectl -n g2a-relatorio get pods -l app=relatorio; kubectl -n g2a-relatorio get configmap
kubectl -n g2a-relatorio patch deploy relatorio --type=json -p='[{"op":"replace","path":"/spec/template/spec/containers/0/env/0/valueFrom/configMapKeyRef/name","value":"relatorio-conf"}]'
kubectl -n g2a-relatorio rollout status deploy/relatorio --timeout=240s

# ---------- T03 (13%) A ServiceAccount inspetor lê recursos do cluster inteiro
# Nó, PV e StorageClass não têm namespace: Role não serve. ClusterRole + ClusterRoleBinding.
kubectl create clusterrole g2a-ver-nos --verb=get,list --resource=nodes
kubectl create clusterrolebinding g2a-inspetor-nos --clusterrole=g2a-ver-nos --serviceaccount=g2a-inspecao:inspetor

# ---------- T04 (14%) NetworkPolicy negar-tudo em g2a-dados
# Políticas se somam: a primeira fecha tudo, a segunda abre um caminho. podSelector {} = todos os pods do namespace.
cat <<'YAML' | kubectl -n g2a-dados apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: negar-tudo }
spec:
  podSelector: {}
  policyTypes: [Ingress]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: db-da-api }
spec:
  podSelector: { matchLabels: { app: db } }
  policyTypes: [Ingress]
  ingress:
    - from: [{ podSelector: { matchLabels: { app: api } } }]
      ports: [{ protocol: TCP, port: 80 }]
YAML
sleep 6

# ---------- T05 (15%) Pod app lendo um ConfigMap por variável e um Secret por arquivo
kubectl -n g2a-app-config create configmap app-config --from-literal=MODO=producao
kubectl -n g2a-app-config create secret generic app-senha --from-literal=SENHA=mock-g2a
# Configuração por variável é lida uma vez, na partida; por arquivo, é atualizada se o Secret mudar.
cat <<'YAML' | kubectl -n g2a-app-config apply -f -
apiVersion: v1
kind: Pod
metadata: { name: app }
spec:
  containers:
    - name: app
      image: busybox:1.37
      command: [sleep, "360000"]
      env:
        - name: MODO
          valueFrom: { configMapKeyRef: { name: app-config, key: MODO } }
      volumeMounts: [{ name: senha, mountPath: /etc/senha, readOnly: true }]
  volumes:
    - { name: senha, secret: { secretName: app-senha } }
YAML
kubectl -n g2a-app-config wait --for=condition=Ready pod/app --timeout=120s

# ---------- T06 (12%) O pod cliente recebe a resposta do Service cotacao
# Há endpoints, então o seletor está certo. O que não bate é a porta: targetPort 8080, container na 80.
kubectl -n g2a-cotacao get endpointslices -l kubernetes.io/service-name=cotacao -o jsonpath='{.items[*].ports}{"\n"}'
kubectl -n g2a-cotacao patch svc cotacao --type=json -p='[{"op":"replace","path":"/spec/ports/0/targetPort","value":80}]'

# ---------- T07 (12%) Pedido de certificado aprovado e usuário com acesso de leitura
# O pedido fica Pending até alguém aprovar. Aprovado, o certificado aparece em status.certificate (base64).
kubectl get csr g2a-bia
kubectl certificate approve g2a-bia
espera 30 sh -c "kubectl get csr g2a-bia -o jsonpath='{.status.certificate}' | grep -q ."
kubectl get csr g2a-bia -o jsonpath='{.status.certificate}' | base64 -d > "$D/bia.crt"
openssl x509 -in "$D/bia.crt" -noout -subject
# O certificado só prova quem é. O que pode fazer vem do RBAC: o nome do usuário é o CN do certificado.
kubectl -n g2a-projetos create role le-pods --verb=get,list --resource=pods
kubectl -n g2a-projetos create rolebinding bia-le-pods --role=le-pods --user=bia

# ---------- T08 (10%) StorageClass g2a-rapido com provisionamento dinâmico
# Os campos da StorageClass ficam na raiz (não há spec). O provisionador é o mesmo da classe padrão do cluster.
prov="$(kubectl get sc -o jsonpath='{range .items[?(@.metadata.annotations.storageclass\.kubernetes\.io/is-default-class=="true")]}{.provisioner}{"\n"}{end}' | head -1)"
cat <<YAML | kubectl apply -f -
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata: { name: g2a-rapido }
provisioner: $prov
reclaimPolicy: Retain
volumeBindingMode: WaitForFirstConsumer
YAML
cat <<'YAML' | kubectl -n g2a-rapido-sc apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: dados }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: g2a-rapido
  resources: { requests: { storage: 100Mi } }
---
apiVersion: v1
kind: Pod
metadata: { name: usa }
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: usa
      image: busybox:1.37
      command: [sleep, "360000"]
      volumeMounts: [{ name: dados, mountPath: /dados }]
  volumes:
    - name: dados
      persistentVolumeClaim: { claimName: dados }
YAML
# O PVC só sai de Pending quando o pod é agendado: é o WaitForFirstConsumer.
kubectl -n g2a-rapido-sc wait --for=condition=Ready pod/usa --timeout=180s
kubectl -n g2a-rapido-sc get pvc dados -o jsonpath='{.spec.volumeName}' > "$D/pv.txt"; cat "$D/pv.txt" 

sleep 8
