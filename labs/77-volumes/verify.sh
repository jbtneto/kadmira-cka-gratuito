#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=oficina

compartilhado() {
  igual "$(jp $ns pod/duo '{.status.phase}')" Running &&
    [ -n "$(jp $ns pod/duo '{.spec.volumes[0].emptyDir}')" ] &&
    igual "$(jp $ns pod/duo '{.spec.containers[?(@.name=="leitor")].volumeMounts[0].readOnly}')" true &&
    [ -n "$(curl_no "http://$(jp $ns pod/duo '{.status.podIP}')/hora.txt")" ] &&
    ! kubectl -n $ns exec duo -c leitor -- sh -c 'echo x > /usr/share/nginx/html/teste' 2>/dev/null
}
checa compartilhado "O pod duo precisa de dois containers (escritor e leitor) com um emptyDir em comum: o nginx do leitor serve /hora.txt gravado pelo escritor, e a montagem do leitor é só de leitura." compartilhado

memoria() {
  igual "$(jp $ns pod/cache '{.status.phase}')" Running && igual "$(jp $ns pod/cache '{.spec.volumes[0].emptyDir.medium}')" Memory &&
    igual "$(jp $ns pod/cache '{.spec.volumes[0].emptyDir.sizeLimit}')" 64Mi &&
    jp $ns pod/cache '{.spec.containers[0].volumeMounts[*].mountPath}' | grep -qw /cache
}
checa memoria "O pod cache precisa de um emptyDir com medium Memory e sizeLimit 64Mi, montado em /cache." memoria

do_no() {
  igual "$(jp $ns pod/logs-no '{.status.phase}')" Running && igual "$(jp $ns pod/logs-no '{.spec.nodeName}')" "$W1" &&
    igual "$(jp $ns pod/logs-no '{.spec.volumes[0].hostPath.path}')" /var/log &&
    kubectl -n $ns exec logs-no -- ls /host-logs/pods >/dev/null 2>&1 &&
    ! kubectl -n $ns exec logs-no -- sh -c 'echo x > /host-logs/teste-cka' 2>/dev/null
}
checa do-no "O pod logs-no precisa rodar no nó $W1 e montar /var/log do nó em /host-logs, só para leitura." do_no

destravar() { igual "$(jp $ns pod/projetado '{.status.phase}')" Running && [ -n "$(kubectl -n $ns exec projetado -- cat /etc/tema/cor 2>/dev/null)" ]; }
checa destravar "O pod projetado precisa estar Running, com o arquivo /etc/tema/cor vindo do ConfigMap tema." destravar

fim "emptyDir vive com o pod, hostPath vive no nó, e volume de ConfigMap precisa do ConfigMap."
