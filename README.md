# big-memoria

Liga a mesma memória em todos os agentes de código deste Mac e mostra se ela continua funcionando.

A busca é feita pelo [deja-vu](https://github.com/vshulcz/deja-vu) (MIT), que lê as conversas já gravadas no disco. Este projeto só instala, confere e desfaz a ligação. O índice fica em `~/.cache/deja` e não sai da máquina.

## Comandos

| Comando | O que faz |
|---|---|
| `memoria instalar` | Faz backup e liga todos os harnesses |
| `memoria verificar` | Mostra o estado de cada um |
| `memoria reparar` | Religa só o que estiver com problema |
| `memoria desfazer` | Desliga tudo e devolve a retenção do Claude Code |
| `memoria buscar óculos zeiss` | Procura nas conversas antigas |

`verificar` e `buscar` aceitam `--json`.

## App da barra

```bash
bash scripts/build-app.sh   # compila e instala em ~/Applications/Memoria.app
```

O app carrega uma cópia de `bin/memoria`. Depois de mudar o comando, compile de novo.

## Testes

```bash
bash tests/test_memoria.sh
```

O teste usa uma pasta HOME temporária e não toca nas configurações reais.

## Bom saber

- O Codex só roda o resumo automático depois que você aprova em `/hooks`.
- `memoria instalar` muda `cleanupPeriodDays` do Claude Code para 3650 dias. O padrão apaga conversas após 30.
- Conversas abertas em `My_Credentials` não entram no índice (`EXCLUDED`, em `bin/memoria`). Isso não impede um agente de abrir a pasta.
- Os backups ficam em `~/.memoria/backups`, só para o seu usuário, e podem conter chaves. Os 10 mais recentes são mantidos.
- `deja forget` tira uma conversa do índice, mas refaz o índice inteiro e leva alguns minutos.
- Para incluir outro harness, acrescente uma linha em `HARNESSES`, em `bin/memoria`.
