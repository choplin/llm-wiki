---
name: llm-wiki-distill
description: >-
  Distill the llm-wiki knowledge base — run the distill primitives (consolidate
  duplicates and orphans into keepers, refresh stale notes, split oversized
  ones), archive notes that no longer earn reach, and drive close-concern when
  a bounded concern ends — so the KB stays high-signal and does not bloat.
  Use at a wrap-up, when captures have piled up, when several notes cover the
  same thing, when notes have gone stale, or when a project/branch ends.
  Triggers on "distill the wiki", "consolidate the KB", "tidy up the wiki",
  "refresh stale notes", "resolve conflicting notes", "find contradictions",
  "close out this concern". Should NOT trigger for the initial quick capture
  (use llm-wiki-capture) or for building structure/overview notes (use
  llm-wiki-overview).
allowed-tools: Read, Write, Edit, Glob, Bash
user-invocable: true
---

# llm-wiki: Distill

Distill is the KB's **first-class process**: notes are born reasonably shaped
(the writer is an AI), so there is no maturity ladder to climb — what keeps the
KB high-signal is continuously *reworking* it. This skill owns the judgment
half: which primitive to run, on what, and when. The model (primitives'
semantics, the frontmatter footprint contract, archive, close-concern) is
defined in **llm-wiki-base** — apply it first to resolve `$wiki` and verify that
llm-wiki is initialized. This skill never runs setup.

## Select what to distill (an operating judgment, not a flow)

Selection strategies are **inputs to the same primitives**, chosen at run time
from what the session needs — none of them is a separate workflow. `scan`
emits the distill footprint (`updated`/`distilled`/`distill_count`) for
exactly this:

```sh
zk -W "$wiki" scan --orphan                 # unlinked → consolidate candidates
zk -W "$wiki" scan --tag <topic>            # a topic's cohort
zk -W "$wiki" scan <scope>/                 # one concern's notes
zk -W "$wiki" scan | jq -s 'sort_by(.distilled // "0000")[:10][]'   # stalest first (never-distilled sort first)
zk -W "$wiki" scan | jq -c 'select(.distilled == null)'             # never distilled
```

Other selectors — size (an oversized body → `split`) and time cohorts — are
judged from the notes themselves. Pick the notes, then apply a primitive.

Contradiction selection is a semantic pass, not a `scan` filter:

1. Bound a cohort with `scan`: use one scope, one topic tag, or a linked
   neighborhood instead of the whole notebook.
2. Read every candidate's full body with `show`.
3. Compare material claims after aligning their subject, time, and conditions.
   Differences limited to wording, detail, or organization are compatible and
   may be duplication; claims that cannot both hold under the aligned
   qualifiers are contradictory.
4. Send duplicates to `consolidate` and contradictions to `refresh` for
   evidence-backed adjudication.

`scan` only bounds this work; it cannot detect semantic contradictions. Run
the pass when a conflict is suspected, while refreshing or closing the
relevant concern, or as a deliberate periodic review of one high-value cohort.
Do not make a whole-notebook contradiction pass routine maintenance: its cost
grows with the full text that must be read and compared.

## The primitives

Every primitive ends the same way: update the reworked note's footprint
(`updated` and `distilled` to today, `distill_count` +1 — see the contract in
llm-wiki-base), weave `[[slug]]` links, then `zk -W "$wiki" reindex`. A
reworked note that links nowhere is a smell. `refresh` that confirms a note
unchanged still updates `distilled`/`distill_count` (the revisit is the fact
being recorded) but not `updated` (no content edit). An unresolved contradiction
is an incomplete `refresh` and follows the explicit footprint exception below.

### consolidate — merge what covers the same thing

1. Confirm that the notes' material claims are compatible: all claims can be
   retained without deciding which note is true. If claims conflict for the
   same subject, time, and conditions, stop and use `refresh` instead.
2. Pick (or write) the keeper; make it self-contained — one idea, or one
   decision + its *why* (alternatives rejected), readable months later.
3. Fold the other notes' content in; keep source links where content came from
   research.
4. Repoint inbound links to the keeper (`zk -W "$wiki" links "<path>"` shows
   them), then **delete the source notes — always** (history lives in git).
5. Orphans (`scan --orphan`) are consolidate candidates too: absorb them into
   the note they belong with, or link them in if they stand alone.
6. While consolidating, fix placement: a note that is really cross-cutting
   belongs in a permanent concern (repo or `global/`) — move the file.

### refresh — revisit the stalest notes

1. Select by `distilled` oldest-first (never-distilled sorts first — see above),
   or select both sides of a known contradiction.
2. Reread each note against the available evidence and what is known now. Reopen
   durable source locators when present. For a contradictory pair, align the
   subject, time, and conditions before deciding whether the claims actually
   conflict.
3. Resolve supported claims by updating, tightening, linking, or confirming the
   notes. If explicit qualifiers remove an apparent contradiction, keep the
   notes distinct when they describe different subjects, times, or conditions.
   Consolidate only when they describe the same claim set after clarification.
4. A note found inaccurate or replaced is not refreshed. Add a successor
   `[[slug]]` wikilink to the supported note, then archive it (below). A claim
   that was true only for an obsolete time or version is replaced when its note
   presents the claim as current; an explicitly historical note remains a
   distinct supported note.
5. If the evidence cannot decide a contradiction, keep both notes live and
   add reciprocal `[[slug]]` links plus a brief statement of the unresolved
   claims and missing evidence to both bodies. Set `updated` for those content
   edits, but do not advance `distilled` or `distill_count`: the refresh did not
   complete. Report the evidence gap; do not consolidate or archive merely to
   force a resolution.

### split — break up an oversized note

1. Cut the note into self-contained pieces, one idea each, in the same scope.
2. Link the pieces to each other (`[[slug]]`) and repoint inbound links to the
   right piece.
3. **Delete the source note — always** (history lives in git).

## Archive (retire from reach)

A note that no longer earns reach — inaccurate, replaced by a successor, or a
close-concern keeper that is only worth keeping on request — is **moved, not
tagged or deleted**:

```sh
zk -W "$wiki" archive "<scope>/<slug>.md"    # → _archived/<scope>/<slug>.md, reindexed
```

Before archiving a *replaced* note, add a `[[slug]]` wikilink to its successor
in the note body — the link, not a tag, is what records the succession.
Archived notes stay in the index (inbound slug links keep resolving) and are
excluded from reach by default; `LLM_WIKI_INCLUDE_ARCHIVED=1` opts back in.

## close-concern (when a bounded concern ends)

Drive the composite defined in llm-wiki-base. For **every** note in the closing
concern's directory, make a **positive keep decision**:

1. **Distill up** — worth keeping live: rework it (consolidate/refresh as
   fits) into the **parent** concern (the permanent concern above, the parent
   bounded concern, or `global/` if none) and move the file there.
2. **Archive** — worth keeping only on request:
   `zk -W "$wiki" archive "<scope>/<slug>.md"` (the scope path is preserved
   under `_archived/`).

Anything not positively kept goes down with the directory: once keepers are
moved out, **remove the directory** — that removal is the deletion, and the
directory being gone is the closed status. Then fix inbound `[[dir/slug]]`
links that pointed into the closed directory (distilled-up notes have a new
home) and `zk -W "$wiki" reindex`.

**Known gap:** zk has no merge/consolidate command and no rename-safe link
refactoring — repointing links is manual, agent-judged editing. Every time it
is painful, append a line to `_gaps.md` (see llm-wiki-base). That log is the
evidence for whether custom tooling is ever justified.

## Success Criteria

- [ ] Reworked notes are self-contained, linked into the graph, and their
      footprint reflects the operation (`distilled` today, `distill_count`
      incremented; `updated` only if content changed).
- [ ] consolidate/split source notes were deleted, with inbound links repointed
      to the keeper/pieces first.
- [ ] Retired notes were archived by moving (successor wikilink added when
      replaced), never tagged or silently deleted.
- [ ] When a bounded concern was closed, every note got a positive keep
      decision (distill-up / archive), the directory was removed, and inbound
      links were repointed.
- [ ] Selection was an in-session judgment (orphans / staleness / cohort /
      size / bounded contradiction pass), not a separate maintained workflow.
- [ ] Contradictory notes went through evidence-backed refresh; unresolved pairs
      remained live with reciprocal links and the evidence gap recorded, and an
      inaccurate/replaced note was archived only after a successor wikilink was
      added.
- [ ] Consolidation/rename friction was logged to `_gaps.md`.
