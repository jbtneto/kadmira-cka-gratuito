# Ambiente local do curso CKA

Um cluster Kubernetes de três nós na sua máquina, criado com **kind**: cada nó é um container Docker montado
com `kubeadm`, do mesmo jeito que os nós da prova. Os caminhos são os mesmos
(`/etc/kubernetes/manifests`, `/etc/kubernetes/pki`, `/var/lib/etcd`).

## Pré-requisitos
| Programa | Para quê | Instalar |
|---|---|---|
| Docker (Docker Desktop, Colima ou Docker Engine) | roda os nós | docker.com, ou `brew install colima docker` |
| kind 0.33 ou mais novo | cria o cluster | `brew install kind` ou kind.sigs.k8s.io |
| kubectl | fala com o cluster | `brew install kubectl` |
| openssl | labs 28, 74 e 76 (já vem no macOS e no Linux) | — |
| helm | lab 37 | `brew install helm` |

Recursos: 4 CPUs e 8 GB de memória para o Docker são suficientes. Internet na primeira vez de cada lab que
instala algo (metrics-server, cert-manager, Traefik, ferramentas do etcd).

Windows: use o WSL 2 com Docker Desktop e rode tudo de dentro do WSL.

## Subir e derrubar
```bash
ambiente/cka up                       # cerca de um minuto
export KUBECONFIG=~/.kube/cka.config  # em cada terminal novo
kubectl get nodes
ambiente/cka down                     # apaga tudo
ambiente/cka reset                    # apaga e cria de novo
```
O curso usa um kubeconfig próprio (`~/.kube/cka.config`). Seus outros clusters não são tocados.

## Nós
| Nó | Papel |
|---|---|
| `cka-control-plane` | control plane |
| `cka-worker` | worker |
| `cka-worker2` | worker |

Entrar num nó (equivale ao `ssh` da prova, já como root): `ambiente/cka ssh cka-worker`.

Os nós do kind não trazem editor de texto; o `ambiente/cka up` instala o `vim` em cada um (precisa de
internet). Se a instalação falhar, edite com `sed` ou copie o arquivo para fora e para dentro com `docker cp`.

## Labs
```bash
ambiente/cka labs              # lista
ambiente/cka lab 45            # prepara e mostra o enunciado
ambiente/cka verificar 45      # corrige
ambiente/cka dica 45
ambiente/cka solucao 45
ambiente/cka limpar 45         # desfaz o que o lab criou
```
Os arquivos de trabalho de cada lab ficam em `~/cka/<número>/`.

Os labs 20 e 22 usam um segundo cluster, `cka-kubeadm`, criado e apagado por eles
(kubeconfig em `~/.kube/cka-kubeadm.config`).

## O que os labs instalam no cluster
| Componente | Versão | Quem instala | Onde fica |
|---|---|---|---|
| metrics-server | v0.9.1 | labs 54 e 82 (o lab 37 instala por Helm) | `kube-system` |
| cert-manager | v1.21.3 | lab 43 | `cert-manager` |
| CRDs da Gateway API | v1.7.0 | labs 72 a 76 e 92 | cluster |
| Traefik (Ingress e Gateway API) | v3.7 | labs 72 a 76 e 92 | `traefik`, NodePort 30880 (HTTP) e 30843 (HTTPS) |
| etcdctl e etcdutl | a versão do etcd do cluster | labs 24 e 92 | dentro do nó do control plane |

Versões conferidas em 2026-11-16; ficam no topo de `lib.sh`.

## Problemas comuns
| Sintoma | O que fazer |
|---|---|
| `Falta o programa 'kind'` | instalar o kind (tabela acima) |
| `kubectl` fala com outro cluster | `export KUBECONFIG=~/.kube/cka.config` |
| o preparo de um lab falhou | veja `~/cka/.setup.log`; em geral é falta de internet ou cluster parado |
| pods sem rede ou presos em `Terminating` depois do lab 24 | `ambiente/cka reset` |
| o cluster ficou irrecuperável depois dos labs 11, 85, 86, 87 ou 88 | `ambiente/cka limpar <n>`; se não resolver, `ambiente/cka reset` |
| porta 30080, 30880 ou 30843 não responde do seu computador | é esperado: essas portas só existem dentro dos nós. Teste com `ambiente/cka ssh cka-control-plane` e `curl localhost:30880` |
| Colima sem memória | `colima stop && colima start --cpu 4 --memory 8` |

## Outra versão do Kubernetes
```bash
CKA_IMAGEM=kindest/node:v1.36.4 ambiente/cka up
```
As imagens de cada versão do kind estão nas notas de versão: github.com/kubernetes-sigs/kind/releases.

