# Lab 88 — Troubleshooting de rede

**Cenário.** No namespace `malha`, o pod `cliente` precisa chamar o Service `painel` (nginx, porta 80):

```bash
kubectl -n malha exec cliente -- wget -qO- -T 4 http://painel
```

Não funciona. Os pods do `painel` estão `Running` e prontos.

## Missão
Faça a chamada acima devolver a página do nginx. Há **três** defeitos, em camadas diferentes.
Não apague nem recrie o Deployment `painel`.

## Roteiro de investigação, de baixo para cima
```bash
# 1. O pod responde pelo IP dele? (isola a aplicação e a rede de pods)
kubectl -n malha get pods -o wide
# 2. O Service tem endpoints? (isola seletor e portas)
kubectl -n malha get svc,endpointslices
# 3. O nome resolve? (isola o DNS)
kubectl -n malha exec cliente -- nslookup painel
# 4. Os componentes de rede do cluster estão de pé?
kubectl -n kube-system get ds,pods
# 5. Existe alguma política de rede no caminho?
kubectl -n malha get networkpolicy
```

Corrigir: `ambiente/cka verificar 88`
