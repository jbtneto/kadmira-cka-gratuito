#!/usr/bin/env bash
# Quatro pods com labels combinados e um YAML com três erros.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns base estudo; rm -rf "$home/06"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/06"
kubectl create namespace base
i=0
for l in "camada=front,ambiente=dev" "camada=back,ambiente=prod" "camada=front,ambiente=prod,temporario=sim" "camada=back,ambiente=dev" "camada=back,ambiente=prod"; do
  i=$((i + 1))
  kubectl -n base run "p$i" --image="$IMG_BUSYBOX" --labels="$l" --command -- sleep 360000
done
cat > "$home/06/pod.yaml" <<YAML
apiVersion: v2
kind: Pod
metadata:
  name: consertado
  namespace: base
  labels:
    app: consertado
spec:
containers:
  - name: app
    imagem: $IMG_BUSYBOX
    command: ["sleep", "360000"]
YAML
kubectl -n base wait --for=condition=Ready pod --all --timeout=120s
