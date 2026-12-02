#!/usr/bin/env bash
# Cria no primeiro worker um serviço do systemd que falha por falta de permissão de execução.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
CFG=/var/lib/kubelet/config.yaml
limpar() {
  no "$W1" sh -c 'systemctl disable --now coletor >/dev/null 2>&1; rm -f /etc/systemd/system/coletor.service /usr/local/bin/coletor.sh; systemctl daemon-reload'
  if no "$W1" test -f "$CFG.cka-05"; then
    no "$W1" sh -c "cp $CFG.cka-05 $CFG && rm -f $CFG.cka-05 && systemctl restart kubelet"
    espera 120 sh -c "kubectl get node $W1 --no-headers | grep -qw Ready"
  fi
  rm -rf "$home/11"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/11"
no "$W1" cp "$CFG" "$CFG.cka-05"
no "$W1" sh -c 'cat > /usr/local/bin/coletor.sh <<SCRIPT
#!/bin/sh
while true; do echo "coletor: \$(date) tudo certo"; sleep 30; done
SCRIPT
chmod 0644 /usr/local/bin/coletor.sh
cat > /etc/systemd/system/coletor.service <<UNIT
[Unit]
Description=Coletor de exemplo do curso CKA

[Service]
ExecStart=/usr/local/bin/coletor.sh
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl start coletor >/dev/null 2>&1 || true'
