# big-memoria

One shared memory for all the AI agents on your Mac. A command and a menu bar app connect your agents to their old conversations, and show you if the connection still works.

**New to this? Start with the guide:** [English](https://bigmemory.bigbase.click/) · [Português](https://bigmemory.bigbase.click/pt/) · [Español](https://bigmemory.bigbase.click/es/)

[deja-vu](https://github.com/vshulcz/deja-vu) by vshulcz does the search. It reads the conversations that your agents already saved on your disk. This project only installs, checks, repairs and removes the connection.

## Install

You need macOS 14 or later, [Homebrew](https://brew.sh), and the Xcode command line tools for the app.

```bash
brew install deja-vu
git clone https://github.com/danielvm-git/big-memoria
cd big-memoria
./bin/memoria install        # connect your agents
bash scripts/build-app.sh    # optional: build the menu bar app
open ~/Applications/Memoria.app
```

Close your agents and open them again. Then ask one of them about something you did last week.

## Commands

| English | Português | Español | What it does |
|---|---|---|---|
| `install` | `instalar` | `instalar` | Backs up the settings and connects all agents |
| `check` | `verificar` | `comprobar` | Shows the state of each agent |
| `repair` | `reparar` | `reparar` | Connects again only what has a problem |
| `search redis queue` | `buscar` | `buscar` | Searches the old conversations |
| `hide my-secrets` | `esconder` | `ocultar` | Keeps the conversations of a folder out of the memory |
| `undo` | `desfazer` | `deshacer` | Disconnects all agents |

The command and the app use English, Portuguese or Spanish, from your system language. To select one, set `MEMORIA_LANG` to `en`, `pt` or `es`.

## Agents

Claude Code, Codex, Cursor, OpenCode, Antigravity, ZCode, MiMo, Pi, Oh My Pi and Hermes. We asked each one a real question about an old conversation on 29 December 2026, with deja-vu 0.26.3. Gemini CLI is also connected, but Google stopped it for personal accounts.

To add an agent that deja-vu supports, add one line to `HARNESSES` in `bin/memoria`.

## Before you install

- **It changes the settings of your agents.** A backup goes to `~/.memoria/backups` first. The backups can contain keys, so only your user can read them.
- **It changes one Claude Code setting.** `cleanupPeriodDays` becomes 3650, because Claude Code deletes conversations after 30 days. `memoria undo` restores your value.
- **The index stays on your Mac**, in `~/.cache/deja`. When an agent uses an old conversation, it sends that text to its AI provider.
- **`hide` is not a lock.** It keeps conversations out of the index. An agent can still open the folder.
- **Codex needs your approval.** Type `/hooks` in Codex and approve the deja items.

## Tests

```bash
bash tests/test_memoria.sh
```

The test uses a temporary home folder. It does not touch your real settings.

## License

[MIT](LICENSE). deja-vu is a separate project, also with the MIT license.
