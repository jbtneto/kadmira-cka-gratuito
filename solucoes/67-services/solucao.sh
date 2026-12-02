#!/usr/bin/env bash
# Solução comentada do lab 67.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=rede

# 1) expose copia o seletor do Deployment. --port é a porta do Service; --target-port é a do container.
kubectl -n $ns expose deploy catalogo --port=8080 --target-port=80

# 2) NodePort com porta fixa. O expose não tem flag para nodePort: o caminho é gerar o YAML
#    (kubectl expose ... --type=NodePort --dry-run=client -o yaml), acrescentar nodePort: 30080 e aplicar.
#    Alternativa imperativa: kubectl create service nodeport catalogo-externo --tcp=80:80 --node-port=30080,
#    mas ela usa o seletor app=catalogo-externo, que precisa ser corrigido depois.
cat > "$home/67/np.yaml" <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: catalogo-externo
spec:
  type: NodePort
  selector:
    app: catalogo
  ports:
    - port: 80
      targetPort: 80
      nodePort: 30080
YAML
kubectl -n $ns apply -f "$home/67/np.yaml"
rm -f "$home/67/np.yaml"

# 3) Os endpoints do busca existem (seletor certo, pods prontos), mas apontam para a porta 8080.
#    O container escuta na 80. Corrige o targetPort.
kubectl -n $ns get endpointslices -l kubernetes.io/service-name=busca -o jsonpath='{.items[*].ports}'; echo
kubectl -n $ns patch svc busca --type=json -p='[{"op":"replace","path":"/spec/ports/0/targetPort","value":80}]'

# 4) Quem está atrás do Service: os endereços do EndpointSlice.
kubectl -n $ns get endpointslices -l kubernetes.io/service-name=catalogo \
  -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{"\n"}{end}' > "$home/67/pods-catalogo.txt"
cat "$home/67/pods-catalogo.txt"
sleep 3
