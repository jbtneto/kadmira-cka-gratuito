# Lab 11 — Linux dentro do nó

**Onde:** nó `cka-worker`. Entre com `ambiente/cka ssh cka-worker` (você já é root; na prova é `ssh` e `sudo -i`).
As respostas em arquivo ficam em `~/cka/11/`, **na sua máquina**, não dentro do nó.

## Tarefas
1. Grave em `~/cka/11/kubelet.txt` o estado do serviço `kubelet` do nó: uma linha dizendo se está ativo,
   outra dizendo se está habilitado no boot.
2. O nó tem um serviço chamado `coletor` que não sobe. Descubra o motivo, conserte e deixe o serviço
   **ativo e habilitado**.
3. Sem usar `kubectl`, descubra quais containers estão em execução no nó e grave os nomes em
   `~/cka/11/containers.txt`.
4. Faça o nó aceitar no máximo **60 pods** (o padrão é 110), alterando a configuração do kubelet.

## Comandos desta aula
```bash
systemctl status <serviço>      systemctl is-active <serviço>     systemctl is-enabled <serviço>
systemctl start|stop|restart|enable|disable <serviço>             systemctl daemon-reload
journalctl -u <serviço> --no-pager | tail -20
crictl ps        crictl ps -a        crictl logs <id>        crictl images
```

Corrigir: `ambiente/cka verificar 11`
