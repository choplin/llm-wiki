---
name: llm-wiki-capture
description: >-
  The write path of the llm-wiki knowledge base (a zk notebook): every new note
  enters the KB through this skill. Captures a piece of knowledge as a note, so
  it is not lost and can be reached later — written into the current concern's
  scope directory with no classification (reworking is distill's job), tagged
  with free topical tags, and linked to related existing notes. Use whenever
  knowledge should be saved into the KB: a valuable
  finding, decision, or fact surfacing during work, whether the user asks
  ("capture this into the wiki", "save this finding to the KB", "note this in
  llm-wiki", "remember this in the wiki") or the agent itself judges it worth
  keeping. Should NOT trigger for shaping/merging notes already captured (use
  llm-wiki-distill), team-shared repo docs (README/docs/), or transient state
  for resuming the same session shortly (keep it in session).
allowed-tools: Read, Write, Edit, Glob, Bash
user-invocable: true
---

# llm-wiki: Capture a Note

Write knowledge into the KB as a note. This skill is the KB's write path —
every new note enters through capture. Fast, no heavy shaping — the goal is to
not lose it and to make it reachable.

Apply **llm-wiki-base** first: resolve `$wiki`, verify that llm-wiki is already
initialized, and resolve the current concern's scope directory `$scope`
(repo-name, or `global`). This skill never initializes or updates the notebook.
It handles only the capture half — it drops the note into the current concern
as-is, with no classification.

## Steps

1. **Readiness + scope** — per llm-wiki-base. Stop and direct the user to
   llm-wiki-init if the readiness check fails; never run setup here. In a git
   repo the scope derives automatically (`<repo-name>/`). Outside one — non-dev
   or cross-cutting work — there is no automatic source: **propose** a concern
   from the session context and **confirm it with the user**, then ensure
   `mkdir -p "$wiki/$scope"`. Resolving the locator is not classification; the
   note is still a dumb drop.

2. **Avoid duplication (reach before writing).** Search for an existing note on
   the same thing before creating a new one:
   ```sh
   zk -W "$wiki" scan -m "<topic keywords>"
   ```
   - If a note already covers it, **append to / edit that note** (Edit tool) and
     link the two, rather than creating a near-duplicate.
   - **Collision safety:** `zk new` with a filename slug that already exists in
     the scope is a *silent no-op* — it keeps the existing file and returns its
     path, dropping the new body. So before creating, check
     `"$wiki/$scope/<slug>.md"` (slug = the title's kebab-case, or the explicit
     `--extra slug` value below); if it exists and is a *different* note, choose
     a more specific title or slug.

3. **Create the note** (capture does not classify), piping the body via stdin:
   ```sh
   printf '%s' "<body>" |
     zk -W "$wiki" new "$scope" --title "<Concise Title>"
   ```
   The `new` verb bakes in `-i` (reads the body from stdin into the template's
   `{{content}}`) and `-p` (prints the path, no editor opens).
   - **Non-ASCII title → explicit English slug (required).** The title may be
     Japanese, but the filename must stay a readable English slug — zk would
     otherwise transliterate CJK into a pinyin-style slug (per llm-wiki-base
     "Filenames & links"). Add `--extra slug="<english-kebab-slug>"`:
     ```sh
     printf '%s' "<body>" |
       zk -W "$wiki" new "$scope" --title "<日本語タイトル>" --extra slug="<english-kebab-slug>"
     ```

4. **Tag it.** The template seeds `tags: []` — add free topical/domain tags by
   editing the frontmatter (e.g. `tags: [raft, consensus]`). The template's
   distill footprint (`created`/`updated`/`distilled: `/`distill_count: 0`) is
   left as seeded.

5. **Link it in.** Add `[[slug]]` links to related notes found in step 2 (use the
   slug = the target's filename without `.md`, which is not always the title's
   kebab-case; `[[dir/slug]]` for cross-scope). This is what keeps the KB from
   scattering. Never link by natural title — that form does not resolve in zk.

6. **Re-index** so links and tags register:
   ```sh
   zk -W "$wiki" reindex
   ```

## Success Criteria

- [ ] Note is under `$wiki/$scope/`, filename is the slugged title — or the
      explicit English `--extra slug` when the title is not plain ASCII (no
      pinyin-style transliterated filename was created).
- [ ] Carries at least one free topical tag; the distill footprint is as the
      template seeded it.
- [ ] Linked to related existing notes with `[[slug]]` (not `[[Natural Title]]`).
- [ ] No near-duplicate created — an existing note was extended instead when one
      already covered the topic.
- [ ] If zk + conventions were awkward here, a line was appended to `_gaps.md`
      (see llm-wiki-base).
