---
name: llm-wiki-retrieve
description: >-
  Reach the right note(s) in the llm-wiki knowledge base on demand, cheaply —
  the alternative to grepping the repo and reading whole files. Runs a cheap
  scan (title + tags + snippet + links as JSON) over the zk notebook, then
  expands only the notes that matter, and follows [[wikilinks]] to gather
  context. Use before researching a topic from scratch, to check what the KB
  already knows. Triggers on "what does the wiki know about X", "check the KB
  for this", "retrieve from the KB", "search llm-wiki". This is pull-only
  reach — it does not decide when to
  recall or proactively surface notes (that is the memory layer's job). Should
  NOT trigger for writing notes (use llm-wiki-capture).
allowed-tools: Read, Glob, Bash
user-invocable: true
---

# llm-wiki: Retrieve (reach a note on demand)

Find and reach the right note(s) without a full-text grep + whole-file read.
Cheap first, expand only what matters.

Apply **llm-wiki-base** first to resolve `$wiki` and verify that llm-wiki is
initialized. This skill never runs setup. It is **pull-only reach**: it answers
"given I need X, how do I get to it," not "when should I recall" — no proactive
surfacing.

## Two-stage reach

### Stage 1 — cheap scan (a map, not the contents)

Return only title + tags + path + snippet (+ the distill footprint). Do **not**
read full bodies yet.

```sh
zk -W "$wiki" scan -m "<query>"
```

Narrowing options (apply only what the request implies — the KB stays maximally
findable by default; the caller narrows). `scan` forwards these to zk list:

```sh
zk -W "$wiki" scan <scope>/ -m "<query>"       # scope to one concern's directory
zk -W "$wiki" scan --tag raft                  # by topic tag
```

Archived notes (root `_archived/`) are **excluded by default** — retired
material does not pollute reach. Opt in only when the request is explicitly
about history:

```sh
LLM_WIKI_INCLUDE_ARCHIVED=1 zk -W "$wiki" scan -m "<query>"
```

### Stage 2 — expand + traverse (only the relevant ones)

For the notes that look relevant, read the body and follow links to gather
surrounding context:

```sh
zk -W "$wiki" show "<query>"                    # full body of the matches
# resolve a title to a path, then walk its links (inbound then outbound):
p=$(zk -W "$wiki" scan -m "<title>" | jq -r '.path' | head -1)
zk -W "$wiki" links "$p"                        # backlinks + outbound, JSON
zk -W "$wiki" links "$p" --recursive --max-distance 2   # traverse the graph
```

Then Read the specific note files that matter for the task.

## Entry points (index)

To enter by keyword rather than free-text, list the live keyword index and jump
in:

```sh
zk -W "$wiki" tags                       # keywords + note counts (JSON)
zk -W "$wiki" scan --tag <keyword>       # jump into a keyword
```

## Success Criteria

- [ ] Stage 1 returned a compact map (titles/tags/snippets), not full bodies.
- [ ] Full bodies were read only for notes judged relevant.
- [ ] Links were followed where surrounding context mattered.
- [ ] No proactive surfacing beyond what was asked (reach, not recall).
- [ ] The result names the specific notes that answered the query — or states
      explicitly that the KB has nothing on it (a clean miss is a valid outcome,
      silently answering from general knowledge is not).
