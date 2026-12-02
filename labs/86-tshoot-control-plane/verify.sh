#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
de_pe() { kubectl -n kube-system get pods --no-headers 2>/dev/null | grep "^$1-" | grep -q '1/1 *Running'; }

scheduler() { de_pe kube-scheduler && igual "$(jp comando pod/agendado '{.status.phase}')" Running; }
checa scheduler "O kube-scheduler precisa estar 1/1 Running e o pod agendado (namespace comando) precisa sair de Pending." scheduler

controller() { de_pe kube-controller-manager && igual "$(jp comando deploy/escala '{.status.readyReplicas}')" 3; }
checa controller "O kube-controller-manager precisa estar 1/1 Running e o Deployment escala precisa chegar a 3 réplicas prontas." controller

fim "Control plane de pé. Os sintomas eram bem diferentes, mas o conserto foi no mesmo lugar: os manifestos dos static pods."
