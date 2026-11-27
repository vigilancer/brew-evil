---
name: homebrew-scripting
description: >
  Write and edit Ruby **inside Homebrew** — any `.rb` under
  `$(brew --prefix)/Library/Homebrew`, or a task about "brew", "Homebrew Ruby",
  or the brew portable Ruby. Use this skill to work on Homebrew's Ruby files:
  it first resolves Homebrew's exact Ruby, then hands off to the matching Ruby
  skill for the actual editing. It is NOT a general Ruby skill — the Ruby
  language rules live in the `ruby-4-scripting` skill (and a Ruby-3 or
  Ruby-2 skill in future). Also triggers on: "brew ruby", "brew's Ruby",
  "Homebrew Ruby", "brew portable ruby", "brew config ruby", "editing Homebrew
  .rb", "brew test-bot", "brew tests".
allowed-tools: Bash, Read, Write, Edit
---

# Homebrew Scripting — Edit Ruby Inside Homebrew

Homebrew ships its own Ruby and a lot of conventions on top of it. This skill is
the **context layer**: it figures out which Ruby Homebrew is actually running,
then hands off the *editing* to the matching **Ruby language skill**
(`ruby-4-scripting` today; a future skill would cover a different major).

## Workflow — do this in order

1. **Determine the Ruby version first.** Always start here, before touching a
   file. Homebrew's Ruby is the *vendored* portable Ruby, not the macOS system
   Ruby.
   ```bash
   # Path to the interpreter Homebrew itself uses:
   brew config | awk '/Homebrew Ruby:/{print $NF}'

   # Major version (this skill targets major 4):
   BREW_RUBY="$(brew config | awk '/Homebrew Ruby:/{print $NF}')"
   "$BREW_RUBY" -e 'print RUBY_VERSION.split(".")[0]'
   ```
2. **Pick the matching Ruby skill for these files.**
   - Major 4 → use the **`ruby-4-scripting`** skill. This one tells you the
     Ruby-4 language removals and the verify loop.
   - Major 3 or 2 (or a future major) → use that major's Ruby skill instead. Do
     not apply Ruby-4 removals to older Ruby.
3. **Work the file** following that Ruby skill's workflow, then apply the
   Homebrew conventions below so your diff looks native and passes brew's checks.
4. **Verify** on Homebrew's Ruby (step 3 of the language skill).

> Rule of thumb: this skill says *which* Ruby and *where*; the Ruby skill says
> *how* to write correct code for it.

## Why this two-step layout

- The Ruby-language knowledge stays generic and reusable — it is not tied to one
  tool, so the `ruby-4-scripting` skill can be applied to any Ruby-4 code, not
  just Homebrew.
- Homebrew-specific knowledge (Sorbet, magic comments, the vend interpreter,
  brew's test commands) is isolated here, so it can evolve without touching the
  language skill.
- If Homebrew ever moves to a new Ruby major, you edit **this** skill's version
  gate and the matching Ruby skill reference; the language skill stays as-is.

## Homebrew conventions (carry-over)

When editing inside Homebrew, match the existing style — see the details in the
skill's own references and example:

- **Magic comments** (`# typed: <sorbet-level>`, `# frozen_string_literal:
  true`) are on almost every file — preserve them, never loosen/drop them.
- **Sorbet `sig {}`** on methods is real and type-checked by brew's CI — add/keep
  them; a method violating its own `sig` fails type-check CI even if it runs.
- **Layout**: 2-space indent, `snake_case`/`CamelCase`/`UPPER_SNAKE`, YARD-style
  comments.

For the full conventions and a copy-paste Homebrew-flavored example, read the
skill's references:

- `references/homebrew.md` — Sorbet, magic comments, layout, frozen-string
  footguns, and how to run brew's own Ruby.
- `examples/correct.rb` — idiomatic Ruby 4 as it looks inside a real Homebrew
  file (Sorbet `sig {}`, magic comments, removed-method avoidance).

## Quick self-check before finishing

- [ ] Resolved Homebrew's Ruby via `brew config` and it is major 4 (or the
      matching Ruby skill was selected for its actual major).
- [ ] Magic comments (`# typed:`, `# frozen_string_literal:`) untouched.
- [ ] New methods carry a `sig {}` matching the file's Sorbet style.
- [ ] No removed Ruby-4 methods (the language skill lists them).
- [ ] `ruby -c` green AND the file runs under
      `RUBYOPT=-rsyntax_suggest "$BREW_RUBY" -w file.rb`.
