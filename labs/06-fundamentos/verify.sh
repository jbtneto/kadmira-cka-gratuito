#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

checa namespace "O namespace estudo precisa existir e ter o label fase=inicio." \
  igual "$(kubectl get ns estudo -o jsonpath='{.metadata.labels.fase}')" inicio

dois() {
  igual "$(jp estudo pod/duplo '{.status.phase}')" Running &&
    igual "$(jp estudo pod/duplo '{.spec.containers[*].name}' | tr ' ' '\n' | sort | tr '\n' ' ')" "aux web " &&
    jp estudo pod/duplo '{.spec.containers[?(@.name=="web")].image}' | grep -q nginx &&
    jp estudo pod/duplo '{.spec.containers[?(@.name=="aux")].image}' | grep -q busybox &&
    igual "$(jp estudo pod/duplo '{.status.containerStatuses[*].ready}')" "true true"
}
checa dois-containers "O pod duplo (namespace estudo) precisa de dois containers prontos: web (nginx) e aux (busybox)." dois

seletor() {
  local f="$home/06/prod-back.txt"
  [ -s "$f" ] && grep -qw p2 "$f" && grep -qw p5 "$f" && ! grep -qwE 'p1|p3|p4' "$f"
}
checa seletor "O arquivo ~/cka/06/prod-back.txt precisa ter os pods p2 e p5, e só eles." seletor

anotar() {
  igual "$(jp base pod/p1 '{.metadata.annotations.responsavel}')" time-a &&
    igual "$(jp base pod/p3 '{.metadata.annotations.responsavel}')" time-a &&
    [ -z "$(jp base pod/p2 '{.metadata.annotations.responsavel}')" ] &&
    [ -z "$(jp base pod/p3 '{.metadata.labels.temporario}')" ] && igual "$(jp base pod/p3 '{.metadata.labels.camada}')" front
}
checa anotar "Os pods p1 e p3 (camada=front) precisam da anotação responsavel=time-a, os outros não; e o p3 precisa perder só o label temporario." anotar

yaml() {
  igual "$(jp base pod/consertado '{.status.phase}')" Running &&
    kubectl apply --dry-run=client -f "$home/06/pod.yaml" -o name | grep -qx pod/consertado
}
checa yaml "O pod consertado precisa estar Running em base, e o arquivo ~/cka/06/pod.yaml precisa ser um Pod válido." yaml

fim "Namespace, pod, label, anotação e YAML: a base de tudo o que vem depois."
