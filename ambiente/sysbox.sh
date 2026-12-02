#!/usr/bin/env bash
# Cluster do curso SEM o kind e SEM --privileged: cada nó é um contêiner sysbox da imagem kindest/node, e o cluster é
# montado com `kubeadm init` e `kubeadm join`. É o modo da nuvem (VM do runner, Linux com sysbox). O resultado é o
# mesmo do kind para quem estuda: 1 control plane + workers, etcd e control plane em static pods, kubelet no systemd,
# /etc/kubernetes, e os mesmos nomes de nó (<cluster>-control-plane, <cluster>-worker, <cluster>-worker2).
#
# Carregado pelo lib.sh quando CKA_MODO=sysbox. Uso:
#   sysbox_cluster_up <cluster> <imagem-do-nó> <workers> <kubeconfig>
#   sysbox_cluster_down <cluster>
#
# Por que não o kind dentro do sysbox (medido na AWS em 2026-11-22, sysbox 0.7.1; ver docs/TESTE-VIABILIDADE.md):
#   1. O `mount` da imagem do nó (util-linux 2.41) usa a API nova de montagem do kernel, que o sysbox recusa
#      ("permission denied"). LIBMOUNT_FORCE_MOUNT2=always força a chamada antiga, que o sysbox aceita.
#   2. O script de entrada do kind faz `mount -o remount,ro /sys`. No sysbox isso deixa o /sys do HOST só de leitura
#      e nenhum contêiner sysbox novo inicia ("VFS: Mount too revealing"). Por isso o nó inicia direto no systemd.
#      ATENÇÃO: quem é root num nó consegue fazer o mesmo. Conserto no host: mount -o remount,rw /sys.
#   3. O gancho do containerd que monta /kind/product_* em cada pod não funciona no sysbox: é removido.
#   4. O DNS do Docker (127.0.0.11) no resolv.conf do nó faz o CoreDNS entrar em laço: troca-se pelo gateway da
#      rede, com as regras de NAT ajustadas (o mesmo que o script de entrada do kind faz).

SYSBOX_PODS="${SYSBOX_PODS:-10.244.0.0/16}"
SYSBOX_MEM_NO="${SYSBOX_MEM_NO:-2g}"

_sysbox_no() { # _sysbox_no <cluster> <nome-do-nó>
  docker run -d --runtime=sysbox-runc --label "kadmira.cluster=$1" --name "$2" --hostname "$2" --network "kadmira-$1" \
    --memory "$SYSBOX_MEM_NO" --memory-swap "$SYSBOX_MEM_NO" --entrypoint /sbin/init "$SYSBOX_IMAGEM" >/dev/null || return 1
  local i=0
  while [ "$i" -lt 60 ]; do docker exec "$2" systemctl is-active containerd >/dev/null 2>&1 && break; sleep 1; i=$((i + 1)); done
  docker exec -i "$2" sh <<'NO'
    echo kind > /kind/product_name; cat /proc/sys/kernel/random/uuid > /kind/product_uuid
    # DNS, como o script de entrada do kind faz: o resolv.conf passa a apontar para o gateway da rede e as regras de
    # NAT do DNS do Docker (127.0.0.11) passam a valer para esse endereço, inclusive para o tráfego que vem dos pods.
    # O Docker refaz o resolv.conf e as regras a cada início do contêiner, então isso roda como serviço, antes do kubelet.
    cat > /usr/local/bin/kadmira-dns-do-no <<'DNS'
#!/bin/sh
grep -q 127.0.0.11 /etc/resolv.conf || exit 0
gw=$(ip route | awk '/^default/{print $3}')
iptables-save \
  | sed -e "s/-d 127\.0\.0\.11/-d $gw/g" \
        -e 's/-A OUTPUT \(.*\) -j DOCKER_OUTPUT/\0\n-A PREROUTING \1 -j DOCKER_OUTPUT/' \
        -e "s/--to-source :53/--to-source $gw:53/g" \
        -e "s/p -j DNAT --to-destination 127\.0\.0\.11/p --dport 53 -j DNAT --to-destination 127.0.0.11/g" \
  | iptables-restore
sed "s/127\.0\.0\.11/$gw/g" /etc/resolv.conf > /tmp/resolv && cat /tmp/resolv > /etc/resolv.conf
DNS
    chmod +x /usr/local/bin/kadmira-dns-do-no
    printf '[Unit]\nDescription=DNS do no (Kadmira, modo sysbox)\nBefore=kubelet.service\nAfter=network.target\n[Service]\nType=oneshot\nExecStart=/usr/local/bin/kadmira-dns-do-no\n[Install]\nWantedBy=multi-user.target\n' > /etc/systemd/system/kadmira-dns-do-no.service
    systemctl enable kadmira-dns-do-no.service >/dev/null 2>&1
    # Sonda do vigia (ver _sysbox_no_travado): uma montagem feita pelo systemd, como as do kubelet.
    printf '[Unit]\nDescription=Sonda de montagem (Kadmira, modo sysbox)\n[Service]\nType=oneshot\nEnvironment=LIBMOUNT_FORCE_MOUNT2=always\nExecStart=/bin/sh -c "mkdir -p /run/kadmira-vigia && mount -t tmpfs tmpfs /run/kadmira-vigia && umount /run/kadmira-vigia"\n' > /etc/systemd/system/kadmira-vigia.service
    /usr/local/bin/kadmira-dns-do-no
    jq 'del(.hooks)' /etc/containerd/cri-base.json > /tmp/cri-base.json && cp /tmp/cri-base.json /etc/containerd/cri-base.json
    for s in kubelet containerd; do
      mkdir -p /etc/systemd/system/$s.service.d
      printf '[Service]\nEnvironment=LIBMOUNT_FORCE_MOUNT2=always\n' > /etc/systemd/system/$s.service.d/20-mount2.conf
    done
    # Para quem entra no nó: o mount do terminal também precisa da chamada antiga.
    echo 'export LIBMOUNT_FORCE_MOUNT2=always' > /etc/profile.d/mount2.sh
    grep -q LIBMOUNT_FORCE_MOUNT2 /etc/environment 2>/dev/null || echo 'LIBMOUNT_FORCE_MOUNT2=always' >> /etc/environment
    # Espelho de imagens da VM (infra/deploy/espelho-imagens.sh), no gateway da rede, porta 5000: o containerd tenta
    # o espelho primeiro e, se ele não existir ou não tiver a imagem, vai ao registro de origem. Com o espelho, os
    # pods sobem mesmo com a saída do nó para a internet bloqueada.
    gw=$(ip route | awk '/^default/{print $3}')
    for r in docker.io=https://registry-1.docker.io registry.k8s.io=https://registry.k8s.io quay.io=https://quay.io; do
      mkdir -p "/etc/containerd/certs.d/${r%%=*}"
      printf 'server = "%s"\n[host."http://%s:5000"]\n  capabilities = ["pull", "resolve"]\n' "${r#*=}" "$gw" > "/etc/containerd/certs.d/${r%%=*}/hosts.toml"
    done
    grep -q config_path /etc/containerd/config.toml || printf '\n[plugins."io.containerd.grpc.v1.cri".registry]\n  config_path = "/etc/containerd/certs.d"\n' >> /etc/containerd/config.toml
    systemctl daemon-reload && systemctl restart containerd
NO
}

sysbox_cluster_down() { # sysbox_cluster_down <cluster>
  [ -f "/tmp/kadmira-vigia-$1.pid" ] && { kill "$(cat "/tmp/kadmira-vigia-$1.pid")" 2>/dev/null; rm -f "/tmp/kadmira-vigia-$1.pid"; }
  docker ps -aq --filter "label=kadmira.cluster=$1" | xargs -r docker rm -f -v >/dev/null 2>&1
  docker network rm "kadmira-$1" >/dev/null 2>&1
  return 0
}

# Defeito do sysbox 0.7.1 (visto na AWS em 2026-11-23): quando um processo de dentro do nó morre no meio de uma
# chamada que o sysbox intercepta (um contêiner encerrado enquanto ainda monta os volumes, por exemplo), o sysbox-fs
# registra "error receiving fd via SCM_RIGHTS: connection reset by peer" e deixa de atender AQUELE nó: dali em
# diante toda montagem e todo openat2 em /sys feitos pelo kubelet e pelo containerd voltam "Function not implemented".
# Os pods novos não iniciam e os antigos ficam em Terminating. `docker exec` continua funcionando, o que engana.
# Reiniciar o contêiner do nó resolve (uns 25 s): o estado do nó está no disco dele e o kubelet volta sozinho.

# _sysbox_no_travado <nó>: testa uma montagem feita a partir do systemd do nó (o mesmo caminho do kubelet), com o
# serviço kadmira-vigia.service que o _sysbox_no instala (a imagem do nó não tem D-Bus, então nada de systemd-run).
_sysbox_no_travado() {
  docker exec "$1" systemctl start kadmira-vigia.service >/dev/null 2>&1 && return 1
  # Só conta como travado se o nó está de pé e o systemd responde: nó parado ou reiniciando não é este defeito.
  [ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)" = true ] && docker exec "$1" systemctl is-system-running >/dev/null 2>&1
  [ "$(docker exec "$1" systemctl is-active containerd 2>/dev/null)" = active ] || return 1
  # Segunda tentativa, para não reiniciar por uma falha passageira.
  sleep 2
  ! docker exec "$1" systemctl start kadmira-vigia.service >/dev/null 2>&1
}

# sysbox_cluster_curar <cluster> [kubeconfig]: reinicia os nós travados e espera o cluster voltar. Devolve 0 se não
# havia nada a fazer ou se voltou.
sysbox_cluster_curar() {
  local n ruins=""
  for n in $(docker ps --filter "label=kadmira.cluster=$1" --format '{{.Names}}'); do
    if _sysbox_no_travado "$n"; then ruins="$ruins $n"; fi
  done
  [ -n "$ruins" ] || return 0
  for n in $ruins; do
    echo "$(date -u +%H:%M:%S) nó $n travado pelo sysbox: reiniciando." >&2
    docker restart "$n" >/dev/null
  done
  local i=0
  while [ "$i" -lt 60 ]; do
    sleep 3; i=$((i + 1))
    kubectl --kubeconfig "${2:-$KUBECONFIG}" get nodes --no-headers 2>/dev/null | grep -qvw Ready || { sleep 10; return 0; }
  done
  echo "Os nós não voltaram a Ready depois do reinício." >&2
  return 1
}

# sysbox_cluster_vigia <cluster> <kubeconfig>: fica de olho no cluster e conserta sozinho, a cada 10 s. O
# sysbox_cluster_up deixa um vigia rodando em segundo plano; o sysbox_cluster_down o encerra. O que ele fez fica em
# /tmp/kadmira-vigia-<cluster>.log.
sysbox_cluster_vigia() {
  while sysbox_cluster_existe "$1"; do
    sysbox_cluster_curar "$1" "$2" >> "/tmp/kadmira-vigia-$1.log" 2>&1
    sleep 10
  done
}

sysbox_cluster_existe() { [ -n "$(docker ps -q --filter "label=kadmira.cluster=$1" --filter "name=$1-control-plane")" ]; }

sysbox_cluster_up() { # sysbox_cluster_up <cluster> <imagem> <workers> <kubeconfig>
  local c=$1 workers=$3 kc=$4 cp="$1-control-plane" k="kubectl --kubeconfig /etc/kubernetes/admin.conf" w nomes="" versao join i
  SYSBOX_IMAGEM=$2
  docker info --format '{{range $k, $v := .Runtimes}}{{$k}} {{end}}' 2>/dev/null | grep -qw sysbox-runc || { echo "O Docker daqui não tem o runtime sysbox-runc."; return 1; }
  [ "$(findmnt -n -o OPTIONS /sys 2>/dev/null | cut -d, -f1)" != ro ] || { echo "O /sys do host está só de leitura (rode: mount -o remount,rw /sys)."; return 1; }
  sysbox_cluster_down "$c"
  docker network create --label "kadmira.cluster=$c" "kadmira-$c" >/dev/null || return 1
  _sysbox_no "$c" "$cp" || return 1
  i=1
  while [ "$i" -le "$workers" ]; do
    if [ "$i" = 1 ]; then w="$c-worker"; else w="$c-worker$i"; fi
    _sysbox_no "$c" "$w" || return 1
    nomes="$nomes $w"; i=$((i + 1))
  done
  versao="$(docker exec "$cp" kubeadm version -o short)"
  docker exec "$cp" sh -c "kubeadm init --kubernetes-version $versao --pod-network-cidr $SYSBOX_PODS --ignore-preflight-errors=all > /tmp/kubeadm-init.log 2>&1" \
    || { echo "kubeadm init falhou:"; docker exec "$cp" tail -5 /tmp/kubeadm-init.log; return 1; }
  docker exec "$cp" sh -c "sed 's|{{ .PodSubnet }}|$SYSBOX_PODS|' /kind/manifests/default-cni.yaml | $k apply -f - >/dev/null && $k apply -f /kind/manifests/default-storage.yaml >/dev/null
    mkdir -p /root/.kube && cp /etc/kubernetes/admin.conf /root/.kube/config"
  join="$(docker exec "$cp" kubeadm token create --print-join-command)"
  for w in $nomes; do
    docker exec "$w" sh -c "$join --ignore-preflight-errors=all > /tmp/kubeadm-join.log 2>&1" &
  done
  wait
  mkdir -p "$(dirname "$kc")"
  docker exec "$cp" cat /etc/kubernetes/admin.conf > "$kc" && chmod 600 "$kc"
  i=0
  while [ "$i" -lt 150 ]; do
    if [ "$(docker exec "$cp" sh -c "$k get nodes --no-headers 2>/dev/null | grep -cw Ready")" = "$((workers + 1))" ]; then
      # Vigia em segundo plano (ver sysbox_cluster_vigia). Precisa do sysbox.sh no mesmo lugar para se recarregar.
      nohup setsid bash -c ". '${BASH_SOURCE[0]}'; sysbox_cluster_vigia '$c' '$kc'" >/dev/null 2>&1 < /dev/null &
      echo $! > "/tmp/kadmira-vigia-$c.pid"
      return 0
    fi
    sleep 2; i=$((i + 1))
  done
  echo "Os nós não ficaram Ready:"; docker exec "$cp" sh -c "$k get nodes"
  return 1
}
