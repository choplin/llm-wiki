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
- **Use it with or without the agent.** Agent Skills orchestrate the same
  Markdown notebook that humans can inspect with zk, so the knowledge remains
  visible and usable outside an agent session.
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

The note is stored under a directory for the current Git repository, grouped by
topic, connected to related notes, and returned by the retrieval request. You
can verify the same result yourself:

```bash
zk find "retry"
```

If you already had a global zk configuration, select the notebook explicitly:

```bash
zk -W "${XDG_DATA_HOME:-$HOME/.local/share}/llm-wiki" find "retry"
```

Outside a Git repository, the agent proposes where the knowledge belongs and
asks you to confirm before writing.

## Knowledge model

The model describes knowledge independently of how it is stored.

| Concept | Meaning |
|---|---|
| **Note** | One reusable finding or decision |
| **Scope** | The one home context assigned to a Note |
| **Topic** | A loose grouping shared by Notes across Scopes |
| **Relationship** | A specific connection from one Note to another |
| **Evidence locator** | A durable address that can be reopened to verify a Note later |

Scope is the only reserved classification axis. Every Note has exactly one:
a permanent concern for an open-ended area such as a repository, a bounded
concern for work that eventually closes and may nest under another concern, or
the global Scope when no concern applies.

Notes do not pass through maturity states. Knowledge that no longer deserves
normal retrieval can be retired without deleting its history.

## How the model is stored

The conceptual model maps to one local zk notebook of plain files and
directories:

```text
llm-wiki/
├── global/
│   └── <slug>.md
├── <permanent-concern>/
│   ├── <slug>.md
│   └── <bounded-concern>/
│       └── <slug>.md
└── _archived/
    └── <scope-path>/
        └── <slug>.md
```

| Concept | Storage representation |
|---|---|
| Scope | A possibly nested directory path |
| Note | One `<slug>.md` file |
| Topic | A value in the `tags` frontmatter field |
| Relationship | A `[[wikilink]]` reference in the Note body |
| Evidence locator | A value in the `sources` frontmatter field |

Storage behavior that supports the model is kept separate from those concept
representations:

| Storage behavior | Representation |
|---|---|
| Creation and maintenance footprint | The `created`, `updated`, `distilled`, and `distill_count` frontmatter fields |
| Retirement | Move the file to `_archived/<scope-path>/<slug>.md` |
| Searchability | zk's computed index; there is no separate service or concern registry |
| Saved Overview | An optional human-facing navigation document, excluded from normal retrieval and not treated as a knowledge Note |

Archived files remain available for explicit history requests but are excluded
from normal retrieval. Read the
[note model and its design rationale](docs/note-model.md) for the complete
frontmatter contract, source verification rules, and concern closure.

## Operations over the model

Four independent operations act on the knowledge model. They are entry points,
not stages that every Note must pass through.

| Operation | User goal | Conceptual inputs | Effect |
|---|---|---|---|
| **Capture** | Preserve knowledge from the current work | Current Scope, related Notes, Topics, and known Evidence locators | Create a Note or enrich an existing one |
| **Retrieve** | Answer from saved knowledge | A query, optionally narrowed by Scope or Topic, plus relevant Relationships | Return relevant Notes and context without writing |
| **Overview** | Understand a theme rather than one answer | A Topic cohort and the Relationships among its Notes | Synthesize a map; save an optional navigation document only when requested |
| **Distill** | Keep existing knowledge useful | Selected Notes, their Relationships, and their Evidence locators | Consolidate, refresh, split, or retire material |

Nothing runs in the background. Retrieve may report that a Note is stale and
suggest Distill, but it never starts maintenance itself.

Distill has three primitives:

| Primitive | Effect |
|---|---|
| `consolidate` | Merge compatible overlap into one keeper and preserve its relationships |
| `refresh` | Verify material claims against recorded evidence, then confirm or update them; inaccurate or replaced material may be retired |
| `split` | Replace an oversized Note with focused, related Notes |

Archiving is a retirement outcome, not a fourth primitive. Closing a bounded
concern is a composite workflow that decides which Notes move to a broader
Scope and which retire from normal retrieval.

## From intent to operation, Agent Skill, and verb

For normal use, tell the agent what outcome you want. The matching Agent Skill
implements the operation by combining zk verbs with direct Markdown edits.
Operations and verbs are not one-to-one: Capture and Distill require judgment,
so no single verb performs either operation by itself.

| Intent | Example instruction | Operation | Agent Skill | Supporting zk verbs and edits | Writes Notes |
|---|---|---|---|---|---|
| Save knowledge | “Capture this finding into the wiki.” | Capture | `llm-wiki-capture` | `scan`, `new`, frontmatter/body edits, `reindex` | Yes |
| Recall knowledge | “What does the wiki know about the retry policy?” | Retrieve | `llm-wiki-retrieve` | `scan`, `show`, `links`, `tags` | No |
| Map a theme | “Give me an overview of reliability.” | Overview | `llm-wiki-overview` | `scan`, `tags`, `links`, `graph`; edits and `reindex` only when saving the Overview | Only when asked |
| Maintain knowledge | “Distill the reliability notes.” | Distill | `llm-wiki-distill` | `scan`, `show`, `links`, Markdown moves/edits, `archive`, `reindex` | Yes |

The verb list shows supporting commands and edits, not a complete execution
trace. Humans can inspect the same notebook directly through the `find`,
`show`, `links`, and `tags` aliases. The [Human access](#human-access) section
lists the interactive commands. `llm-wiki-init` is a separate setup operation;
it is not part of the knowledge-operation model.

## When llm-wiki fits

Choose llm-wiki when you want a small, agent-maintained notebook for working
knowledge and prefer explicit control over automated recall.

| llm-wiki is designed for | Choose another layer for |
|---|---|
| Findings and decisions produced during ongoing work | Compiling a stable source corpus into documentation |
| Explicit, on-demand retrieval | Proactive recall based on conversation or user state |
| Local Markdown files managed through zk | A hosted UI, managed database, or shared service |
| Knowledge with one explicit home Scope | Team documentation that belongs in the repository itself |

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

## Updating the installed skills

`llm-wiki-init` is the setup operation; it is separate from Capture, Retrieve,
Overview, and Distill. Those operation skills never initialize or update the
notebook implicitly. After updating the installed skills, invoke
`llm-wiki-init` deliberately when you want to deploy new templates, aliases, or
completion files.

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
