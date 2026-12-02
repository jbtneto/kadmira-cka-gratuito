#!/usr/bin/env bash
# Biblioteca comum dos labs do curso CKA. Todo setup.sh e verify.sh começa com:
#   . "$(dirname "$0")/../../ambiente/lib.sh"
# Compatível com o bash 3.2 do macOS (sem arrays associativos, sem mapfile).

# O curso usa um kubeconfig próprio para não tocar nos outros clusters de quem estuda.
export KUBECONFIG="${CKA_KUBECONFIG:-$HOME/.kube/cka.config}"
CKA_CLUSTER="${CKA_CLUSTER:-cka}"

# Como o cluster é criado: `kind` (o padrão, no computador de quem estuda) ou `sysbox` (na nuvem: nós como
# contêineres sysbox e kubeadm, sem o kind; ver ambiente/sysbox.sh). Os nomes dos nós são os mesmos nos dois modos.
CKA_MODO="${CKA_MODO:-kind}"
curar() { :; } # no kind não há o que consertar
if [ "$CKA_MODO" = sysbox ]; then
  . "$(dirname "${BASH_SOURCE[0]}")/sysbox.sh"
  # Os labs de kubeadm apagam o cluster descartável com `kind delete cluster --name X`: no modo sysbox, o mesmo
  # comando apaga os contêineres do cluster X.
  # curar: conserta nó travado pelo sysbox antes de preparar um lab (ver sysbox_cluster_curar).
  curar() { sysbox_cluster_curar "$CKA_CLUSTER" "$KUBECONFIG"; }
  kind() {
    if [ "${1:-} ${2:-} ${3:-}" = "delete cluster --name" ]; then sysbox_cluster_down "$4"; else echo "kind não existe no modo sysbox: kind $*" >&2; return 1; fi
  }
fi

# Nós do cluster. No kind, o nome do nó é o nome do container Docker.
CP="${CKA_CP:-$CKA_CLUSTER-control-plane}"
W1="${CKA_W1:-$CKA_CLUSTER-worker}"
W2="${CKA_W2:-$CKA_CLUSTER-worker2}"

# Pasta de trabalho de quem estuda: os labs deixam e procuram arquivos aqui.
home="${ALUNO_HOME:-$HOME/cka}"
mkdir -p "$home"

# Imagens usadas nos labs (as mesmas pré-carregadas nos sandboxes da Kadmira).
IMG_NGINX="nginx:1.27-alpine"
IMG_BUSYBOX="busybox:1.37"

# Versões dos componentes instalados pelos labs (conferidas em 2026-11-16).
METRICS_SERVER_VERSAO="v0.9.1"
CERT_MANAGER_VERSAO="v1.21.3"
GATEWAY_API_VERSAO="v1.7.0"
TRAEFIK_IMAGEM="traefik:v3.7"

falhou=0

# Simulados em partes (a sessão de lab da plataforma tem teto de 60 minutos): com PARTE=a ou PARTE=b, só as tarefas
# da parte entram na correção e a nota é sobre os pontos da parte. As partes ficam no lab.yaml (parte_a, parte_b).
# Sem PARTE, o simulado roda inteiro, como sempre.
PARTE="${PARTE:-}"
_tarefas_da_parte=""
carrega_parte() { # carrega_parte <lab.yaml>
  [ -n "$PARTE" ] || return 0
  _tarefas_da_parte="$(awk -v c="parte_$PARTE:" '$1 == c { gsub(/.*\[|\].*|,/, ""); print }' "$1")"
  [ -n "$_tarefas_da_parte" ] || { echo "Este lab não tem a parte '$PARTE'." >&2; exit 2; }
}
na_parte() { [ -z "$PARTE" ] && return 0; case " $_tarefas_da_parte " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }
minutos_da_parte() { # minutos_da_parte <lab.yaml> <minutos da prova inteira>
  if [ -n "$PARTE" ]; then awk -v c="parte_${PARTE}_min:" '$1 == c { print $2 }' "$1"; else echo "$2"; fi
}

# Uma linha JSON por item da checklist (mesmo formato dos labs da Kadmira).
item() { printf '{"id":"%s","ok":%s,"msg":"%s"}\n' "$1" "$2" "$3"; }

# checa <id> <mensagem se falhar> <comando...>: o item passa se o comando sair com 0.
checa() {
  local id=$1 msg=$2
  shift 2
  if "$@" >/dev/null 2>&1; then item "$id" true ""; else item "$id" false "$msg"; falhou=1; fi
}

# Encerra o verify.sh com a mensagem final e o código de saída certo.
fim() {
  if [ "$falhou" -eq 0 ]; then echo "${1:-Tudo certo.}"; else echo "Ainda há itens pendentes."; fi
  exit "$falhou"
}

# jp <namespace> <recurso> <jsonpath>: lê um campo, vazio se não existir.
jp() { kubectl -n "$1" get "$2" -o jsonpath="$3" 2>/dev/null; }

# no <nó> <comando...>: roda um comando dentro de um nó (como o ssh da prova).
no() {
  local n=$1
  shift
  docker exec -i "$n" "$@"
}

# igual <a> <b>
igual() { [ "$1" = "$2" ]; }

# espera <segundos> <comando...>: repete até o comando sair com 0 ou o tempo acabar.
espera() {
  local t=$1 i=0
  shift
  while [ "$i" -lt "$t" ]; do
    if "$@" >/dev/null 2>&1; then return 0; fi
    sleep 1
    i=$((i + 1))
  done
  return 1
}

# Apaga namespaces de lab e espera sumirem.
limpa_ns() {
  local ns
  for ns in "$@"; do kubectl delete namespace "$ns" --ignore-not-found --wait=true >/dev/null 2>&1 || true; done
}

# curl de dentro do cluster, a partir do nó do control plane (enxerga ClusterIP e IP de pod).
curl_no() { no "$CP" curl -s -m 5 "$@"; }

# Roda um comando num pod descartável e devolve a saída. Uso: pod_tmp <ns> <nome> <comando...>
# Não usa `kubectl run --rm -i`: quando o pod termina antes de o kubectl se ligar à saída dele, a saída se perde
# (visto no lab 69 do CKA na nuvem). Aqui o pod roda até o fim, a saída vem do log e o pod é apagado depois.
pod_tmp() {
  local ns=$1 nome=$2 fase="" i=0
  shift 2
  kubectl -n "$ns" run "$nome" --image="$IMG_BUSYBOX" --restart=Never --command -- "$@" >/dev/null 2>&1 || return 1
  while [ "$i" -lt 60 ]; do
    fase="$(kubectl -n "$ns" get pod "$nome" -o jsonpath='{.status.phase}' 2>/dev/null)"
    case "$fase" in Succeeded | Failed) break ;; esac
    sleep 1; i=$((i + 1))
  done
  kubectl -n "$ns" logs "$nome" 2>/dev/null
  kubectl -n "$ns" delete pod "$nome" --wait=false >/dev/null 2>&1
  [ "$fase" = Succeeded ]
}

# Reinicia os componentes do control plane (static pods) e o kubelet de todos os nós.
# Necessário depois de trocar os dados do etcd: o kube-apiserver guarda um cache e continuaria servindo o estado
# antigo, e os kubelets ficam com pods que a API não conhece mais (pods presos em Terminating).
reinicia_control_plane() {
  no "$CP" sh -c 'for c in kube-apiserver kube-controller-manager kube-scheduler; do
    id=$(crictl ps --name $c -q 2>/dev/null); [ -n "$id" ] && crictl stop $id >/dev/null 2>&1
  done; systemctl restart kubelet'
  sleep 10
  espera 240 kubectl --request-timeout=5s get --raw=/readyz
  no "$W1" systemctl restart kubelet
  no "$W2" systemctl restart kubelet
  espera 120 kubectl wait --for=condition=Ready nodes --all --timeout=5s
}

# A prova traz etcdctl e etcdutl instalados no nó do control plane. Aqui eles vêm do release oficial do etcd,
# na mesma versão do etcd do cluster, e ficam só dentro do nó (um container descartável). Precisa de internet
# na primeira vez.
garante_etcdctl() {
  local versao
  versao="$(kubectl -n kube-system get pod -l component=etcd -o jsonpath='{.items[0].spec.containers[0].image}' | sed 's/.*:v\{0,1\}\([0-9][0-9.]*\).*/\1/')"
  no "$CP" sh -c "
    command -v etcdutl >/dev/null 2>&1 && command -v etcdctl >/dev/null 2>&1 && exit 0
    case \$(uname -m) in aarch64|arm64) arq=arm64 ;; *) arq=amd64 ;; esac
    curl -sfL https://github.com/etcd-io/etcd/releases/download/v$versao/etcd-v$versao-linux-\$arq.tar.gz |
      tar -xz -C /usr/local/bin --strip-components=1 etcd-v$versao-linux-\$arq/etcdctl etcd-v$versao-linux-\$arq/etcdutl
  "
  no "$CP" sh -c 'etcdctl version && etcdutl version'
}

# manifesto <arquivo> <url>: o manifesto de terceiros numa versão fixa. Usa a cópia em ambiente/manifestos/ (o lab
# não depende da internet nem de o endereço continuar no ar); sem a cópia, devolve o endereço de origem.
# CKA_MANIFESTOS aponta outra pasta de cópias (na plataforma a lib vai embutida no script e não tem pasta ao lado).
manifesto() {
  local copia="${CKA_MANIFESTOS:-$(dirname "${BASH_SOURCE[0]}")/manifestos}/$1"
  if [ -f "$copia" ]; then echo "$copia"; else echo "$2"; fi
}

# Instala o metrics-server se ainda não existir (labs de HPA e de kubectl top).
# Em cluster local o kubelet usa certificado autoassinado: por isso o --kubelet-insecure-tls.
garante_metrics_server() {
  # Se a API de métricas já está registrada (pelo manifesto ou pelo Helm do lab 37), não instala de novo.
  if ! kubectl get apiservice v1beta1.metrics.k8s.io >/dev/null 2>&1; then
    kubectl apply -f "$(manifesto "metrics-server-${METRICS_SERVER_VERSAO}.yaml" "https://github.com/kubernetes-sigs/metrics-server/releases/download/${METRICS_SERVER_VERSAO}/components.yaml")" >/dev/null
    kubectl -n kube-system patch deploy metrics-server --type=json \
      -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]' >/dev/null
  fi
  kubectl -n kube-system rollout status deploy/metrics-server --timeout=180s >/dev/null
  espera 120 kubectl top nodes
}

# Os nós do kind não trazem editor de texto. A prova traz o vim: instala em cada nó, sem travar se não houver internet.
instala_editor() {
  local n
  for n in "$@"; do
    docker exec "$n" sh -c 'command -v vim >/dev/null 2>&1 || { apt-get update -qq && apt-get install -y -qq vim; }' >/dev/null 2>&1 ||
      echo "Aviso: não consegui instalar o vim no nó $n (sem internet?). Dentro do nó, edite com sed ou copie o arquivo com docker cp."
  done
}

# Cluster descartável para os labs de kubeadm (aulas 20 e 22): uma versão abaixo, 1 control plane + 1 worker.
KUBEADM_CLUSTER="cka-kubeadm"
KUBEADM_KUBECONFIG="$HOME/.kube/cka-kubeadm.config"
KUBEADM_IMAGEM="${CKA_KUBEADM_IMAGEM:-kindest/node:v1.36.4@sha256:099e049362a1526b2db71494e1947aae99bd16290d7c895f2b7ea312e3cbfaed}"
KUBEADM_VERSAO_ALVO="v1.37"

cria_cluster_kubeadm() {
  if [ "$CKA_MODO" = sysbox ]; then
    sysbox_cluster_up "$KUBEADM_CLUSTER" "$KUBEADM_IMAGEM" 1 "$KUBEADM_KUBECONFIG" || return 1
    instala_editor "$KUBEADM_CLUSTER-control-plane" "$KUBEADM_CLUSTER-worker"
    return 0
  fi
  kind delete cluster --name "$KUBEADM_CLUSTER" >/dev/null 2>&1 || true
  cat <<YAML | kind create cluster --name "$KUBEADM_CLUSTER" --image "$KUBEADM_IMAGEM" --kubeconfig "$KUBEADM_KUBECONFIG" --config=-
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
  - role: worker
YAML
  instala_editor "$KUBEADM_CLUSTER-control-plane" "$KUBEADM_CLUSTER-worker"
}

# cria_app_eco <ns> <nome> [réplicas]: Deployment + Service (porta 80) de um nginx que responde o próprio nome
# em qualquer caminho. Serve para ver, pela resposta, em qual aplicação o tráfego chegou.
cria_app_eco() {
  local ns=$1 nome=$2 replicas=${3:-1}
  cat <<YAML | kubectl -n "$ns" apply -f - >/dev/null
apiVersion: v1
kind: ConfigMap
metadata: { name: $nome-conf }
data:
  default.conf: |
    server {
      listen 80;
      location / { default_type text/plain; return 200 "$nome\n"; }
    }
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: $nome }
spec:
  replicas: $replicas
  selector: { matchLabels: { app: $nome } }
  template:
    metadata: { labels: { app: $nome } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: nginx
          image: $IMG_NGINX
          ports: [{ containerPort: 80 }]
          volumeMounts: [{ name: conf, mountPath: /etc/nginx/conf.d }]
      volumes:
        - name: conf
          configMap: { name: $nome-conf }
---
apiVersion: v1
kind: Service
metadata: { name: $nome }
spec:
  selector: { app: $nome }
  ports: [{ port: 80, targetPort: 80 }]
YAML
  kubectl -n "$ns" rollout status "deploy/$nome" --timeout=180s >/dev/null
}

# Controlador de entrada do curso: Traefik, que atende Ingress e Gateway API com um único Deployment.
# Fica no namespace traefik, com Service NodePort 30880 para HTTP (de dentro de um nó: curl -H 'Host: x' localhost:30880)
# e 30843 para HTTPS.
garante_traefik() {
  kubectl get crd gateways.gateway.networking.k8s.io >/dev/null 2>&1 ||
    kubectl apply -f "$(manifesto "gateway-api-${GATEWAY_API_VERSAO}.yaml" "https://github.com/kubernetes-sigs/gateway-api/releases/download/${GATEWAY_API_VERSAO}/standard-install.yaml")" >/dev/null
  cat <<YAML | kubectl apply -f - >/dev/null
apiVersion: v1
kind: Namespace
metadata: { name: traefik }
---
apiVersion: v1
kind: ServiceAccount
metadata: { name: traefik, namespace: traefik }
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata: { name: traefik-curso }
rules:
  - apiGroups: [""]
    resources: [services, secrets, nodes, namespaces, configmaps, endpoints]
    verbs: [get, list, watch]
  - apiGroups: [discovery.k8s.io]
    resources: [endpointslices]
    verbs: [list, watch]
  - apiGroups: [networking.k8s.io]
    resources: [ingresses, ingressclasses]
    verbs: [get, list, watch]
  - apiGroups: [networking.k8s.io]
    resources: [ingresses/status]
    verbs: [update]
  - apiGroups: [gateway.networking.k8s.io]
    resources: ["*"]
    verbs: [get, list, watch, update, patch]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata: { name: traefik-curso }
roleRef: { apiGroup: rbac.authorization.k8s.io, kind: ClusterRole, name: traefik-curso }
subjects: [{ kind: ServiceAccount, name: traefik, namespace: traefik }]
---
apiVersion: networking.k8s.io/v1
kind: IngressClass
metadata: { name: traefik }
spec: { controller: traefik.io/ingress-controller }
---
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata: { name: traefik }
spec: { controllerName: traefik.io/gateway-controller }
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: traefik, namespace: traefik }
spec:
  replicas: 1
  selector: { matchLabels: { app: traefik } }
  template:
    metadata: { labels: { app: traefik } }
    spec:
      serviceAccountName: traefik
      containers:
        - name: traefik
          image: $TRAEFIK_IMAGEM
          args:
            - --entrypoints.web.address=:80
            - --entrypoints.websecure.address=:443
            - --entrypoints.websecure.http.tls=true
            - --providers.kubernetesingress=true
            - --providers.kubernetesgateway=true
            - --ping=true
          securityContext: { runAsUser: 0 }
          ports: [{ name: web, containerPort: 80 }, { name: websecure, containerPort: 443 }]
          readinessProbe:
            httpGet: { path: /ping, port: 8080 }
---
apiVersion: v1
kind: Service
metadata: { name: traefik, namespace: traefik }
spec:
  type: NodePort
  selector: { app: traefik }
  ports:
    - { name: web, port: 80, targetPort: 80, nodePort: 30880 }
    - { name: websecure, port: 443, targetPort: 443, nodePort: 30843 }
YAML
  kubectl -n traefik rollout status deploy/traefik --timeout=240s >/dev/null
}

# entrada <host> <caminho>: faz uma requisição ao controlador de entrada com o cabeçalho Host indicado.
entrada() { curl_no -H "Host: $1" "http://$(jp traefik svc/traefik '{.spec.clusterIP}')$2"; }

# entrada_tls <host> <caminho> <arquivo de certificado local>: requisição HTTPS ao controlador de entrada,
# validando o certificado apresentado contra o arquivo indicado (sem -k). Só passa se o certificado for aquele.
entrada_tls() {
  no "$CP" sh -c 'cat > /tmp/cka-ca.pem' < "$3"
  curl_no --cacert /tmp/cka-ca.pem --resolve "$1:443:$(jp traefik svc/traefik '{.spec.clusterIP}')" "https://$1$2"
}

# gera_certificado <pasta> <host>: chave e certificado autoassinado (com SAN) para o host, em <pasta>/tls.key e tls.crt.
gera_certificado() {
  openssl req -x509 -newkey rsa:2048 -nodes -days 365 -keyout "$1/tls.key" -out "$1/tls.crt" \
    -subj "/CN=$2" -addext "subjectAltName=DNS:$2" >/dev/null 2>&1
}
