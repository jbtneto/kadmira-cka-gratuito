#!/usr/bin/env bash
# Solução comentada do lab 11. Os comandos com `no "$W1"` são os que você roda dentro do nó.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

# 1) is-active e is-enabled devolvem uma palavra cada. São as respostas que a tarefa quer.
{ no "$W1" systemctl is-active kubelet; no "$W1" systemctl is-enabled kubelet; } > "$home/11/kubelet.txt"

# 2) status mostra "activating (auto-restart)"; o journal mostra o motivo: Permission denied no ExecStart.
no "$W1" sh -c 'journalctl -u coletor --no-pager | tail -3' || true
no "$W1" ls -l /usr/local/bin/coletor.sh
#    O script não tem permissão de execução. chmod, e enable --now liga agora e no boot.
no "$W1" chmod +x /usr/local/bin/coletor.sh
no "$W1" systemctl enable --now coletor
no "$W1" systemctl restart coletor

# 3) crictl fala direto com o containerd. Com a API fora do ar, é o que sobra.
no "$W1" crictl ps -o json | grep '"name"' | sed 's/.*"name": *"\([^"]*\)".*/\1/' | sort -u > "$home/11/containers.txt"

# 4) A configuração do kubelet é um arquivo YAML. Altera (ou acrescenta) maxPods e reinicia o serviço.
no "$W1" sh -c 'f=/var/lib/kubelet/config.yaml
  if grep -q "^maxPods:" $f; then sed -i "s/^maxPods:.*/maxPods: 60/" $f; else echo "maxPods: 60" >> $f; fi
  systemctl restart kubelet'
espera 120 sh -c "[ \"\$(kubectl get node $W1 -o jsonpath='{.status.capacity.pods}')\" = 60 ]"
