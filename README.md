# llm-wiki

> Super tiny LLM wiki — no engine, just zk.

llm-wiki gives coding agents a shared, local knowledge base for reusable
findings and decisions. Notes stay as plain Markdown, and humans and agents use
the same [zk](https://github.com/zk-org/zk) notebook.

The starting point is
[Karpathy's LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f):
a wiki an LLM keeps for itself. llm-wiki turns that idea into a small set of
Agent Skills for capturing, retrieving, and maintaining knowledge that emerges
while work is happening.

## ✨ Why llm-wiki?

- **Start with skills, not a service.** Once zk and jq are available, install
  the Agent Skills and initialize the notebook once. There is no llm-wiki
  service, web UI, or separate agent API to deploy.
- **Retrieve only what matters.** llm-wiki scans compact metadata first, then
  expands relevant notes and follows their links only when the task needs more
  context.
- **Use it with or without the agent.** Humans and agents read the same Markdown
  notebook and use the same zk verbs, so the knowledge remains visible and
  usable outside an agent session.
- **Improve the wiki, not just inspect it.** Distill changes the knowledge base
  by consolidating duplicates, refreshing stale notes, splitting oversized
  notes, and archiving retired material.

Captured findings are immediately available and searchable together through
the human CLI:

```console
$ zk find "bounded"
Circuit breaker  #reliability #api  A bounded probe restores traffic after the circuit opens.
Retry policy  #reliability #api  Bounded retries use [[timeout-budget]] and [[circuit-breaker]].
Timeout budget  #reliability #latency  A bounded timeout reserves cleanup time in the latency budget.
```

![Search across related findings, then open one full Markdown note](docs/media/capture-retrieve-demo.gif)

## 🚀 Quick start

The shortest path to a working wiki is: install the dependencies and skills,
initialize once, then capture and retrieve one finding.

### 1. Install runtime prerequisites

| Requirement | Purpose |
|---|---|
| [zk](https://github.com/zk-org/zk) | Notebook indexing and commands |
| [jq](https://jqlang.org/) | Structured results used by llm-wiki verbs |

[fzf](https://github.com/junegunn/fzf) is optional. Install it only if you want
the interactive `walk` and `browse` commands.

### 2. Choose an installation route

The portable Agent Skills under `skills/` are the source of truth. Choose the
installation route that matches the agent surface you use.

#### Portable Agent Skills

Use the [`skills`](https://github.com/vercel-labs/skills) installer with any
supported agent name. This example targets Claude Code; replace `claude-code`
when installing for another compatible agent. `npx` is needed only for
installation and updates:

```bash
npx skills add choplin/llm-wiki --skill '*' -a claude-code -g -y
```

To install from a local checkout, replace `choplin/llm-wiki` with `./skills`.

#### Claude Code plugin

Add this repository as a Claude Code marketplace, then install the bundled
plugin:

```bash
/plugin marketplace add choplin/llm-wiki
/plugin install llm-wiki@llm-wiki
```

The plugin manifest points to the same root `skills/` tree; it does not carry a
second copy of the skill instructions. For local plugin development, launch
Claude Code from the checkout with `claude --plugin-dir .`.

#### Codex

Install the skills for Codex with their `agents/openai.yaml` presentation and
invocation metadata:

```bash
npx skills add choplin/llm-wiki --skill '*' -a codex -g -y
```

### 3. Initialize llm-wiki

Ask the agent:

> Initialize llm-wiki.

Initialization is explicit and idempotent. Success is reported as:

```text
llm-wiki notebook ready at <data-directory>/llm-wiki
```

The default location is
`${XDG_DATA_HOME:-$HOME/.local/share}/llm-wiki/`. Initialization installs the
note template, zk aliases, interactive commands, and optional shell-completion
files. It does not create notes.

If no global zk configuration exists, initialization also registers llm-wiki
as the default notebook. An existing global configuration is preserved.

### 4. Capture and retrieve a finding

Ask the agent to save a real finding from the current task:

> Capture this finding into the wiki: retries are bounded to protect the
> latency budget.

Then retrieve it:

> What does the wiki know about the retry policy?

The note is stored under the current Git repository's scope, tagged and linked
to related notes, and returned by the retrieval request. You can verify the
same result yourself:

```bash
zk find "retry"
```

If you already had a global zk configuration, select the notebook explicitly:

```bash
zk -W "${XDG_DATA_HOME:-$HOME/.local/share}/llm-wiki" find "retry"
```

Outside a Git repository, the agent proposes a scope and asks you to confirm it
before writing.

## Everyday workflows

Each workflow has one job and an explicit result.

| Workflow | Ask the agent | Result |
|---|---|---|
| **Capture** | “Capture this into the wiki.” | A scoped, tagged, linked note |
| **Retrieve** | “What does the wiki know about X?” | Relevant notes expanded and traversed on demand |
| **Distill** | “Distill the wiki.” | Notes consolidated, refreshed, split, or archived |
| **Overview** | “Give me an overview of X from the wiki.” | A synthesis of the theme and its connections |

Retrieval is pull-only: llm-wiki answers explicit requests and does not inject
notes into unrelated work.

## 🧭 How the knowledge model works

llm-wiki keeps structure small enough to see and edit directly.

![The llm-wiki model: directory scope, wikilinks and tags, then distill maintenance](docs/media/knowledge-model.svg)

| Concern | Representation | Why it exists |
|---|---|---|
| **Scope** | Directory tree | Keeps each note with the repository or bounded effort it belongs to |
| **Relationship** | `[[wikilink]]` | Records a specific connection between notes |
| **Topic** | Free tag | Groups related knowledge across scopes |
| **Retirement** | Root `_archived/` directory | Preserves history without returning it in normal retrieval |

There is no concern registry or maturity-state ladder to synchronize. Note
quality is maintained through three distill operations:

- `consolidate` merges overlapping notes;
- `refresh` verifies and updates stale knowledge;
- `split` replaces an oversized note with focused, linked notes.

Read the
[note model and its design rationale](docs/note-model.md)
for scope rules, source-backed refresh, archive behavior, and concern closure.

## When llm-wiki fits

Choose llm-wiki when you want a small, agent-maintained notebook for working
knowledge and prefer explicit control over automated recall.

| llm-wiki is designed for | Choose another layer for |
|---|---|
| Findings and decisions produced during ongoing work | Compiling a stable source corpus into documentation |
| Explicit, on-demand retrieval | Proactive recall based on conversation or user state |
| Local Markdown files managed through zk | A hosted UI, managed database, or shared service |
| Knowledge scoped to a repository or bounded concern | Team documentation that belongs in the repository itself |

llm-wiki has no measured page-count ceiling. If zk no longer meets the
notebook's latency or recall needs, the Markdown files can be indexed by an
external search layer without changing the note model.

## Human access

When llm-wiki is the configured default notebook, these commands work from any
directory. Otherwise, add
`-W "${XDG_DATA_HOME:-$HOME/.local/share}/llm-wiki"` before the command name.

| Command | Result |
|---|---|
| `zk root` | Print the active notebook's absolute path |
| `zk find <query>` | Matching titles, tags, and snippets |
| `zk show <query>` | Full matching notes |
| `zk links <path>` | Inbound and outbound links |
| `zk tags` | Topic tags with note counts |
| `zk walk <query>` | Interactive link traversal; requires fzf |
| `zk browse [filters…]` | Pick a note and open it in a viewer; requires fzf |

![Filter notes by title and tag while previewing the selected Markdown note](docs/media/zk-browse.png)

Use `zk help` for the human command guide and
`zk config --list aliases` for the complete configured verb list. Archived
notes are excluded by default; opt in when investigating history:

```bash
LLM_WIKI_INCLUDE_ARCHIVED=1 zk find "retry"
```

### Shell completion

Initialization deploys optional completion files but does not modify shell
startup files. To enable bash completion, source the deployed artifact:

```bash
source "${XDG_DATA_HOME:-$HOME/.local/share}/llm-wiki/.zk/completions/llm-wiki.bash"
```

For zsh, initialize the completion system first, then source its artifact:

```zsh
autoload -Uz compinit
compinit
source "${XDG_DATA_HOME:-$HOME/.local/share}/llm-wiki/.zk/completions/llm-wiki.zsh"
```

Add the applicable commands to your own shell startup file to persist the
integration. Re-running `llm-wiki-init` refreshes the deployed artifacts but
never activates them automatically.

### Viewer configuration

`zk browse` opens the selected note with the first configured viewer in this
order: `LLM_WIKI_VIEWER`, llm-wiki's user config, `PAGER`, then `less`. Set the
persistent user-wide preference in
`${XDG_CONFIG_HOME:-$HOME/.config}/llm-wiki/config.toml` (normally
`~/.config/llm-wiki/config.toml`):

```toml
[browse]
viewer = "less -R"

[editor]
command = "code --wait"
```

The editor used by Ctrl-E in `zk browse` and Ctrl-O in `zk walk` is resolved
from `LLM_WIKI_EDITOR`, then `editor.command`, then `EDITOR`, with `vi` as the
final default. Viewer and editor values may contain a whitespace-separated
command and arguments; the selected note path is appended as one final
argument. In `zk browse`, closing the editor also exits the picker.

The llm-wiki config is user-owned and is never overwritten by initialization.
It is separate from the generated zk notebook and global configurations.

## Agent Skills

The installed skills divide setup, writing, reading, and maintenance into
explicit entry points.

| Skill | Use it for |
|---|---|
| `llm-wiki-init` | Initialize the notebook or refresh its installed configuration |
| `llm-wiki-capture` | Save a reusable finding or decision |
| `llm-wiki-retrieve` | Reach relevant notes on demand |
| `llm-wiki-distill` | Consolidate, refresh, split, archive, or close a concern |
| `llm-wiki-overview` | Synthesize a theme from the note graph |

Operation skills never initialize or update the notebook implicitly. After
updating the installed skills, invoke `llm-wiki-init` deliberately when you
want to deploy new templates, aliases, or completion files.

## Development

The release gates require Bats 1.12.0 or later, zk, jq, ripgrep, and
`skill-validator` v1.6.0. Install the validator with Go 1.25.5 or later:

```bash
go install github.com/agent-ecosystem/skill-validator/cmd/skill-validator@v1.6.0
```

Run the deterministic verb regression suite from the repository root:

```bash
./scripts/test-verbs.sh
```

The suite creates an isolated temporary notebook and XDG configuration,
exercises the deployed public verb surface, and removes the fixture on exit. It
does not read or write the user's notebook or zk configuration. Run the skill
structure checks separately with `./scripts/validate-skills.sh`. These are the
same two commands used by GitHub Actions on macOS and Linux.

## Status and limitations

llm-wiki is in initial development. Before 1.0, command names and note
contracts may change, and releases may include incompatible changes. Review the
changelog and invoke `llm-wiki-init` explicitly after updating so the installed
notebook configuration matches the installed skills.

- `zk` and `jq` are required for normal operation.
- The command surface has been verified with zk 0.15.6.
- `fzf` is required only for the interactive human commands.
- Retrieval is explicit; llm-wiki does not decide when to recall a note.
- Initialization does not activate shell completion or modify shell startup
  files.
- Completion files are provided for bash and zsh.

## License

[MIT](LICENSE) © 2026 Akihiro Okuno
