# Lab 34 — Imagens de registro privado

**Cenário.** No namespace `privado`, o Deployment `app` usa a imagem `registro.exemplo.local/time/app:1.0`.
O registro exige login:
- servidor: `registro.exemplo.local`
- usuário: `robo`
- senha: `s3nh4-do-lab`

O registro **não existe de verdade**: os pods vão continuar sem baixar a imagem. O lab confere a configuração.

## Tarefas
1. Crie o Secret `registro-cred` com essa credencial, do tipo próprio para registros.
2. Faça o Deployment `app` usar o Secret para baixar a imagem. Não troque a imagem.
3. Configure a ServiceAccount `construtor` para que qualquer pod que a use receba a credencial automaticamente.

## Como conferir
```bash
kubectl -n privado get secret registro-cred -o jsonpath='{.data.\.dockerconfigjson}' | base64 -d
kubectl -n privado get deploy app -o jsonpath='{.spec.template.spec.imagePullSecrets}'
kubectl -n privado describe sa construtor
```

Corrigir: `ambiente/cka verificar 34`
