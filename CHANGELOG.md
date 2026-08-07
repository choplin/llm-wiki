# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-08-06

### Added

- Portable Agent Skills for initializing, capturing, retrieving, distilling,
  and summarizing a local Markdown knowledge base.
- A shared `zk` command surface for agent and human access, including search,
  graph traversal, interactive browsing, and notebook-root discovery.
- Source-aware note provenance that distinguishes legacy notes, notes without
  durable locators, and source-backed notes.
- User-owned XDG configuration for viewer and editor commands, plus optional
  bash and zsh completion files.
- Claude Code plugin and Codex metadata backed by the same portable skill
  definitions.
- Deterministic skill validation and verb regression tests for macOS and Linux.

[Unreleased]: https://github.com/choplin/llm-wiki/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/choplin/llm-wiki/releases/tag/v0.1.0
