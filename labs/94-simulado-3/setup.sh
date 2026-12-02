#!/usr/bin/env bash
# Monta o cenário do simulado 3 e marca a hora de início.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  no "$W2" systemctl start kubelet >/dev/null 2>&1 || true
  espera 120 kubectl wait --for=condition=Ready "node/$W2" --timeout=5s || true
  limpa_ns prova3
  kubectl delete pv pv-prova3 --ignore-not-found --wait=true >/dev/null 2>&1 || true
  kubectl label node "$W1" camada- >/dev/null 2>&1 || true
  no "$W1" rm -rf /tmp/cka-94
  rm -rf "$home/94"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/94"
kubectl create namespace prova3
# T03: uma versão boa e, por cima, uma versão com imagem inexistente.
kubectl -n prova3 create deployment site --image="$IMG_NGINX" --replicas=3
kubectl -n prova3 rollout status deploy/site --timeout=180s
kubectl -n prova3 set image deploy/site nginx=nginx:9.99-nao-existe
kubectl -n prova3 run sonda --image="$IMG_BUSYBOX" --command -- sleep 360000
# T08: PV com dados cujo PVC foi apagado.
no "$W1" sh -c 'mkdir -p /tmp/cka-94 && chmod 777 /tmp/cka-94 && echo backup-ok > /tmp/cka-94/backup.txt'
cat <<YAML | kubectl apply -f -
apiVersion: v1
kind: PersistentVolume
metadata: { name: pv-prova3 }
spec:
  capacity: { storage: 1Gi }
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: prova3
  hostPath: { path: /tmp/cka-94 }
  nodeAffinity:
    required:
      nodeSelectorTerms:
        - matchExpressions:
            - { key: kubernetes.io/hostname, operator: In, values: ["$W1"] }
YAML
cat <<'YAML' | kubectl -n prova3 apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: antigo }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: prova3
  volumeName: pv-prova3
  resources: { requests: { storage: 1Gi } }
YAML
espera 60 sh -c "[ \"\$(kubectl get pv pv-prova3 -o jsonpath='{.status.phase}')\" = Bound ]"
kubectl -n prova3 create configmap origem --from-literal=uid="$(kubectl get pv pv-prova3 -o jsonpath='{.metadata.uid}')"
kubectl -n prova3 delete pvc antigo --wait=true
kubectl -n prova3 wait --for=condition=Ready pod/sonda --timeout=180s
# T09: kubelet parado no segundo worker.
# Na parte A sozinha (PARTE=a) o nó fica de pé: o defeito é da T09, que está na parte B.
if [ "$PARTE" != a ]; then
  no "$W2" systemctl stop kubelet
  espera 120 sh -c "kubectl get node $W2 --no-headers | grep -q NotReady"
fi
date +%s > "$home/94/.inicio"
