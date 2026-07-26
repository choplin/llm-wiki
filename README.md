# llm-wiki

> Super tiny LLM wiki — no engine, just zk.

An agent-maintained knowledge base for reusable working knowledge. Notes stay
as plain Markdown; humans and agents use the same
[zk](https://github.com/zk-org/zk) notebook and the same commands.

The starting point is
[Karpathy's LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f):
a wiki an LLM keeps for itself. llm-wiki makes that idea operational as a tiny,
agent-maintained notebook for knowledge that emerges while work is happening.

![Capture a finding, keep it as Markdown, and retrieve it through zk](docs/media/hero-demo-placeholder.svg)

> **Demo placeholder.** The storyboard uses dummy knowledge. Replace it with a
> 15–25 second recording of the same sequence: ask an agent to capture a
> finding, show the resulting Markdown note, then retrieve it with `zk find`.

## Why llm-wiki

| Design choice | What it means |
|---|---|
| **No engine** | No llm-wiki service, UI, or agent API. Notes stay in Markdown; zk provides indexing and commands. |
| **One verb set** | Humans and agents share the same zk commands. There is no second implementation to drift. |
| **Distill, not just lint** | Maintenance changes the knowledge base: consolidate, refresh, split, archive, and close concerns. |

### Intended use

Use llm-wiki for knowledge that emerges while work is happening:

- decisions and their rationale;
- reusable findings and patterns;
- constraints that future sessions should not rediscover.

llm-wiki is not:

- a compiler for a stable source corpus;
- user-profile or conversation-history storage;
- a proactive recall system that decides when to surface knowledge.

## 🚀 Quick start

### 1. Install requirements

| Requirement | Needed for |
|---|---|
| [zk](https://github.com/zk-org/zk) | All notebook operations |
| [fzf](https://github.com/junegunn/fzf) | Optional interactive `walk` and `browse` commands |
| [`skills`](https://github.com/vercel-labs/skills) | Installing the Agent Skills |

### 2. Install the skills

`-a` selects the target agent:

```bash
skills add choplin/llm-wiki --skill '*' -a claude-code -g -y
```

### 3. Initialize the notebook

Ask your agent:

> Initialize llm-wiki.

Initialization is explicit and idempotent. It creates or refreshes the notebook
at `${XDG_DATA_HOME:-$HOME/.local/share}/llm-wiki/` and installs:

- the note template;
- the zk aliases;
- the default-notebook configuration when no global zk config exists;
- the interactive commands;
- the shell-completion files.

### 4. Try the core workflows

| Goal | Ask your agent |
|---|---|
| Save a finding | “Capture this into the wiki.” |
| Retrieve knowledge | “What does the wiki know about X?” |
| Maintain quality | “Distill the wiki.” |
| Survey a topic | “Give me an overview of X from the wiki.” |

The same notebook is available directly from the terminal:

```bash
zk find "raft"      # title · tags · snippet
zk walk "raft"      # interactive link walker
zk help             # llm-wiki command reference
```

![Dummy zk browse screen with title and tag filtering plus a Markdown preview](docs/media/cli-browse-placeholder.svg)

> **Screenshot placeholder.** This mock uses dummy notes to show the intended
> `zk browse` experience: filter by title and `#tag`, select a result, and
> inspect its Markdown preview. Replace it with a real terminal capture when
> the demo notebook is ready.

## Everyday workflows

| Workflow | Input | Result |
|---|---|---|
| **Capture** | A reusable finding or decision | A scoped, linked, tagged note |
| **Retrieve** | A question or topic | Matching notes, expanded and traversed as needed |
| **Distill** | A scope, tag, age cohort, or quality signal | Consolidated, refreshed, split, or archived notes |
| **Overview** | A theme | A graph-based synthesis, optionally saved as a curated hub |

All retrieval is pull-only. llm-wiki answers explicit requests; it does not
inject notes into unrelated work.

## 🧭 Knowledge model

![Directory scope, wikilinks and tags, and distill maintenance in the llm-wiki knowledge model](docs/media/knowledge-model.svg)

### Structure

| Element | Representation | Contract |
|---|---|---|
| **Scope** | Directory tree | A note lives under the concern it belongs to. |
| **Relationship** | `[[wikilink]]` | Links express specific connections between notes. |
| **Topic** | Free tag | Tags provide loose, many-to-many grouping. |
| **Retirement** | Root `_archived/` directory | Archived notes remain linkable but leave normal retrieval. |

Typical scopes:

```text
<repo>/                   # open-ended concern
  <bounded-effort>/       # project, branch, or other finite concern
global/                   # cross-cutting knowledge
_archived/                # retired notes, with scope paths preserved
```

The directory tree is the structural truth. There is no concern registry,
stored status, or index note to keep synchronized.

### Distill

Notes have no fleeting-to-permanent maturity ladder. Quality is maintained by
explicit operations:

| Primitive | Use it to | Source-note outcome |
|---|---|---|
| `consolidate` | Merge duplication and absorb useful orphans | Deleted after content and links move to the keeper |
| `refresh` | Recheck stale knowledge and update or confirm it | Kept, updated, or archived if no longer valid |
| `split` | Break an oversized note into focused notes | Deleted after replacement notes and links are complete |

Each note records the process in frontmatter:

```yaml
created: YYYY-MM-DD
updated: YYYY-MM-DD
distilled: YYYY-MM-DD
distill_count: 0
```

### Archive and concern closure

- `archive` moves a retired note to `_archived/<original-scope>/`.
- Normal queries exclude `_archived/`.
- `LLM_WIKI_INCLUDE_ARCHIVED=1` opts into historical retrieval.
- `close-concern` reviews every note in a bounded concern:
  - distill reusable knowledge into the parent concern;
  - archive knowledge worth retaining only as history;
  - remove everything else with the closed directory.

### Boundary and scale

| llm-wiki stores | llm-wiki does not store |
|---|---|
| Session-derived working knowledge | A raw source corpus to recompile |
| Reusable findings and decisions | User identities or conversation history |
| Explicit links, tags, and distill history | Proactive-recall policy |

llm-wiki has no measured page-count ceiling. If zk retrieval no longer meets
the notebook's latency or recall needs, index the same Markdown files with an
external search layer. The note model does not need to migrate.

The complete design rationale is in
[docs/note-model.md](docs/note-model.md).

## Agent skills

| Skill | Responsibility |
|---|---|
| `llm-wiki-init` | Install or refresh the notebook template, aliases, interactive commands, and completion files |
| `llm-wiki-capture` | Write a scoped, tagged, linked note without assigning a maturity state |
| `llm-wiki-retrieve` | Scan, expand, and traverse notes on demand |
| `llm-wiki-distill` | Consolidate, refresh, split, archive, and close bounded concerns |
| `llm-wiki-overview` | Synthesize a theme from the graph and optionally maintain a curated hub |
| `llm-wiki-base` | Define the shared note model, notebook location, command surface, and gap log |

### Setup contract

- Initialization and configuration updates run only through `llm-wiki-init`.
- Operation skills never run setup implicitly.
- If aliases are missing, an operation stops and directs the user to initialize
  or refresh llm-wiki.

## 🔎 Human CLI

Setup registers llm-wiki as zk's default notebook. Run the commands from any
directory as `zk <verb> [args]`.

### Browse and retrieve

| Verb | Result |
|---|---|
| `find <query>` | Matching title, tags, and snippet |
| `show <query>` | Full body of each match |
| `links <path>` | Inbound and outbound links; accepts `--recursive --max-distance N` |
| `tags` | Keyword index |
| `walk <query>` | Human-only interactive link walker |
| `browse [filters…]` | Human-only note picker by title and `#tag` |

`links` accepts a note path, not a title. Agents traverse non-interactively with
`links`; they do not use `walk` or `browse`.

### Agent and maintenance verbs

| Verb | Result |
|---|---|
| `scan [filters…]` | Raw JSON note records |
| `graph [filters…]` | Raw JSON graph |
| `new` | Create a note from the installed template |
| `archive <path>…` | Move notes under `_archived/` and reindex |
| `reindex` | Refresh the zk index |

### Help and archived notes

```bash
zk help                                      # llm-wiki command reference
zk config --list aliases                     # complete configured alias list
LLM_WIKI_INCLUDE_ARCHIVED=1 zk find "raft"   # include archived notes
```

`zk --help` describes native zk commands. `zk help` describes the llm-wiki
surface.

## Shell completion

Initialization deploys bash and zsh completion files but does not modify shell
startup files.

### Bash

```bash
source "${XDG_DATA_HOME:-$HOME/.local/share}/llm-wiki/.zk/completions/llm-wiki.bash"
```

### Zsh

1. Link the completion under the function name required by its `#compdef`:

   ```zsh
   mkdir -p ~/.zsh/functions
   ln -s "${XDG_DATA_HOME:-$HOME/.local/share}/llm-wiki/.zk/completions/llm-wiki.zsh" \
     ~/.zsh/functions/_zk
   ```

2. Add the directory to `fpath` before the first `compinit`. Some macOS setups
   invoke `compinit` from `/etc/zshrc`; put this in `~/.zshenv` when necessary:

   ```zsh
   fpath=($HOME/.zsh/functions(N-/) $fpath)
   ```

3. If zsh keeps an old completion dump, remove that dump once and start a new
   shell.

The integration adds configured llm-wiki aliases and native zk commands to
`zk <TAB>`. llm-wiki tests and documents bash and zsh.

## Repository layout

```text
skills/
  llm-wiki-<name>/
    SKILL.md
  llm-wiki-init/
    assets/
      config.toml       # zk aliases
      default.md        # note template
      global-config.toml  # default-notebook configuration
      llm-wiki.*        # bash and zsh completion
    scripts/
      setup.sh          # idempotent installer
      walk.sh           # interactive link walker
docs/
  media/                # README demos and model diagrams
  note-model.md         # model and design rationale
scripts/
  validate-skills.sh    # strict repository validation
```

Skill names use the `llm-wiki-` prefix because Agent Skills are installed into
a flat namespace.

Install from a local checkout:

```bash
skills add ./skills --skill '*' -a claude-code -g -y
```

## Development

| Task | Command |
|---|---|
| Validate every skill | `./scripts/validate-skills.sh` |
| Install the pre-push hook | `lefthook install` |

Validation uses `skill-validator` v1.5.6 in strict mode. The repository permits
the `user-invocable` frontmatter extension while keeping all other warnings
fatal.
