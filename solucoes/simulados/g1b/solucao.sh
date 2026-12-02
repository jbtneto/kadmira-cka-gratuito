#!/usr/bin/env bash
# Solução comentada do mock exam g1b. Ordem: primeiro o que conserta o cluster, por último o que reinicia o kube-apiserver.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -euo pipefail
P=g1b
. "$(dirname "$0")/../../../ambiente/lib.sh"
. "$(dirname "$0")/../../../simulados/comum.sh"


# ---------- T08 (12%) O segundo worker volta a ficar Ready e o Deployment ronda roda nele
# NotReady quase sempre é o kubelet. O serviço está inactive e disabled: liga agora e no boot.
no "$W2" systemctl is-active kubelet || true
no "$W2" systemctl enable --now kubelet
espera 300 m_no_pronto "$W2"
kubectl -n g1b-ronda rollout status deploy/ronda --timeout=300s

# ---------- T01 (13%) Service painel-externo expondo o Deployment painel
# O comando imperativo não tem flag para o nodePort: cria o Service e depois fixa a porta do nó.
kubectl -n g1b-painel-svc expose deploy painel --name=painel-externo --type=NodePort --port=80 --target-port=80
kubectl -n g1b-painel-svc patch svc painel-externo --type=json -p='[{"op":"replace","path":"/spec/ports/0/nodePort","value":31000}]'
sleep 3; curl_no http://localhost:31000

# ---------- T02 (13%) Static pod vigia-g1b rodando
# Confira onde o kubelet procura antes de gravar: não presuma o caminho.
dir="$(no "$W1" sed -n 's/^staticPodPath: *//p' $KCFG)"
kubectl run vigia-g1b --image=busybox:1.37 --dry-run=client -o yaml --command -- sleep 360000 | no "$W1" sh -c "cat > $dir/vigia-g1b.yaml"
# O kubelet percebe o arquivo sozinho, sem restart, e cria na API um pod espelho com o nome do nó no fim.
espera 120 sh -c "kubectl get pod vigia-g1b-$W1 -o jsonpath='{.status.phase}' | grep -q Running" 

# ---------- T03 (15%) Deployment banco preso aos nós com disco=ssd
kubectl label node "$W1" disco=ssd
kubectl -n g1b-banco create deployment banco --image=busybox:1.37 --replicas=2 -- sleep 360000
kubectl -n g1b-banco patch deploy banco -p '{"spec":{"template":{"spec":{"nodeSelector":{"disco":"ssd"}}}}}'
kubectl -n g1b-banco rollout status deploy/banco --timeout=180s

# ---------- T04 (12%) CronJob fechamento consertado e uma execução manual concluída
# O CronJob só guarda o molde. O defeito aparece no pod de um Job: crie um de teste e olhe.
kubectl -n g1b-fechamento create job fechamento-teste --from=cronjob/fechamento
sleep 8; kubectl -n g1b-fechamento get pods; kubectl -n g1b-fechamento logs job/fechamento-teste --tail=2 || true
kubectl -n g1b-fechamento delete job fechamento-teste
kubectl -n g1b-fechamento patch cronjob fechamento --type=json -p='[{"op":"replace","path":"/spec/jobTemplate/spec/template/spec/containers/0/command","value":["sh","-c","echo fechamento ok"]}]'
kubectl -n g1b-fechamento create job fechamento-manual --from=cronjob/fechamento
kubectl -n g1b-fechamento wait --for=condition=complete job/fechamento-manual --timeout=180s

# ---------- T05 (13%) Ingress vendas entregando o host na aplicação
# O * no fim do caminho vira pathType: Prefix.
kubectl -n g1b-vendas create ingress vendas --class=traefik --rule='vendas.g1b.exemplo.local/*=vendas:80'
sleep 5; entrada vendas.g1b.exemplo.local /

# ---------- T06 (10%) PVC acervo ligado ao PV e pod leitor rodando
# Compare os dois lados: classe, modo de acesso e tamanho precisam casar.
kubectl get pv g1b-pv-acervo; kubectl -n g1b-leitor get pvc acervo
# O spec do PVC é imutável, e um PVC em uso por um pod não é apagado: sai o pod, sai o PVC, e os dois voltam.
kubectl -n g1b-leitor delete pod leitor --wait=true
kubectl -n g1b-leitor delete pvc acervo --wait=true
cat <<'YAML' | kubectl -n g1b-leitor apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: acervo }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: acervo-g1b
  resources: { requests: { storage: 200Mi } }
---
apiVersion: v1
kind: Pod
metadata: { name: leitor }
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: leitor
      image: busybox:1.37
      command: [sleep, "360000"]
      volumeMounts: [{ name: dados, mountPath: /acervo }]
  volumes:
    - name: dados
      persistentVolumeClaim: { claimName: acervo }
YAML
kubectl -n g1b-leitor wait --for=condition=Ready pod/leitor --timeout=180s

# ---------- T07 (12%) Contexto g1b-dev no kubeconfig
# Um contexto é só a ligação entre um cluster, um usuário e um namespace padrão.
kubectl config set-context g1b-dev --cluster="$(kubectl config view --minify -o jsonpath='{.contexts[0].context.cluster}')" \
  --user="$(kubectl config view --minify -o jsonpath='{.contexts[0].context.user}')" --namespace=g1b-dev

sleep 8
