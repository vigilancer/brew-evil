---
name: ruby-4-scripting
description: >
  Write and edit **Ruby 4** — specifically major version 4 (including the version
  shipped with Homebrew). Use this skill when the Ruby will run on major version 4,
  i.e. writing, fixing, reviewing, or refactoring code for Ruby 4. It exists
  because Ruby 4 removes methods that Ruby 3 silently accepted (nil.to_a/to_h
  conversions gone, symbol-to-Method removal, leading-pipe popen removed, etc.).
  This is the Ruby *language* skill; editing those files *inside Homebrew* also
  needs the `homebrew-scripting` skill (magic comments, Sorbet, brew tooling).
  Do NOT use this for generic Ruby, Ruby 3.x, or Ruby 2.x — they do not get the
  Ruby-4 removals. Also triggers on: "Ruby 4", "ruby 4", "ruby4", "Ruby 4.0",
  "мажорный Ruby 4", "Ruby 3 to 4", "Ruby 3.4 to 4", "Homebrew Ruby", "brew Ruby".
allowed-tools: Bash, Read, Write, Edit
---

# Ruby 4 Scripting — Write Correct Ruby 4 (Ruby 3.x and generic Ruby do NOT apply)

Ruby 4 introduced almost no new *syntax*; its real cost is **removing everything
that was deprecated in Ruby 3.0–3.3**. Every bug you hit is almost always one of
those removed features, or a Ruby-3 habit leaking in. This skill guarantees the
code comes out correct against the real target Ruby from the first draft, using
the authoritative material in `references/`.

## Before you write — lock the target

1. **Target interpreter is the Ruby the code will actually run on — major 4.**
   Resolve that interpreter dynamically (don't hardcode a patch version) and
   assert it is major version 4. The skill only covers major 4.
   ```bash
   # Point RUBY at the interpreter the code will run on, then assert major 4.
   export RUBY="$(command -v ruby || echo ruby)"

   # Assert the interpreter is major 4 (the skill only covers major 4).
   case "$("$RUBY" -e 'print RUBY_VERSION.split(".")[0]')" in
     4) : ;;
     *) echo "Error: target Ruby is not major 4 (got $("$RUBY" -e 'print RUBY_VERSION')"
        echo "       — this skill targets major 4 only" >&2; exit 1 ;;
   esac
   ```
2. **This skill is Ruby 4 (major 4) ONLY — gate on it.**
   - Ruby 4 removes methods that Ruby 3 accepted; do **not** apply those removals
     to code targeting Ruby 3.x/2.x.
   - If the user truly needs Ruby 3 semantics — or code that will not run on
     Ruby 4 — this skill does not apply (it needs a different Ruby skill).
   - If the target is Ruby 4, this is the skill to use.
3. **Editing an existing Homebrew file?** Preserve its top-of-file magic
   comments and Sorbet style — those are Homebrew conventions covered by the
   `homebrew-scripting` skill. Focus here on the Ruby-4 behavior itself.

## Workflow — do this in order

1. **Read the existing file first.** Match its indentation (2 spaces), naming
   (`snake_case`/`CamelCase`), and any existing style. If the file uses Sorbet
   `sig {}` or YARD docs (common in Homebrew), keep that style — see
   `homebrew-scripting` for those Homebrew-specific conventions. Don't
   reformat unrelated lines.
2. **Write directly in Ruby 4** from `references/syntax.md` and
   `references/breaking_changes.md` — never draft in Ruby 3 and "fix" later.
   Translation produces exactly the subtle removed-method bugs this skill exists
   to prevent.
3. **Verify immediately** (mandatory loop below) before claiming it works.
4. If unsure whether a method still exists, check it in
   `references/core_methods.md` — or ask the real interpreter (it's offline):
   `"$RUBY" -e 'p.respond_to?(:something)'`.

## Verification loop (mandatory before finishing)

Never claim Ruby is correct without running it on the **target Ruby**. This is
local, offline, and catches the removed-method / syntax errors this skill exists
to prevent:

```bash
# 1. Syntax check (no execution). Exits non-zero on a syntax error.
"$RUBY" -c file.rb

# 2. Run it for real. syntax_suggest makes the error point at the real cause
#    instead of a confusing internal backtrace.
RUBYOPT=-rsyntax_suggest "$RUBY" file.rb arg1 arg2

# 3. Catch removed/deprecated-feature misuse before runtime — warn on and flag
#    anything. Slows the run but surfaces things that would otherwise fail later.
RUBYOPT=-rsyntax_suggest "$RUBY" -w file.rb

# 4. For a snippet with no file:
RUBYOPT=-rsyntax_suggest "$RUBY" -e 'REPL_YOUR_CODE_HERE'
```

If validation fails, read the exact error, map it to a rule in
`references/breaking_changes.md`, fix, and re-run. Loop until green.

## Mental model: "Ruby 4 = Ruby 3 minus the deprecated stuff"

The syntax you already know is still valid Ruby. The traps are **methods and
behaviors that existed in 3.x and silently stopped working in 4.0**. Keep the
checklist from `references/breaking_changes.md` visible and apply it on every
change. The ~12 categories below prevent ~99% of regressions.

1. **`nil` no longer calls `nil.to_a` / `nil.to_h`.** `nil.map { }`,
   `nil.select`, `nil.first`, `nil.each`, `nil.to_h` **raise NoMethodError** now.
   `Hash[[nil, 1]]` raises `ArgumentError` (was `nil.to_a`-coerced before). If a
   value may be nil and you need array/hash semantics, handle nil explicitly —
   don't rely on the implicit conversion.
2. **`Hash.new` with a mutable default returns the SAME object every time.**
   `h = Hash.new([])` then `h[:a] << 1` leaks into `h[:b]`. Use a block default:
   `Hash.new { |hash, key| hash[key] = default }`. (Calling `Hash.new({})` still
   "works" but is a footgun — prefer the block form.)
3. **Keyword args stay strictly separated from positional args** (Ruby 3.0, still
   enforced). `def f(a:)` called as `f(1)` → ArgumentError; `def g(a)` called as
   `g(a: 1)` → ArgumentError. Don't mix.
4. **Symbol → `Method` conversion is removed.** `define_method(:name, :symbol)`
   and other symbol-to-method conversions raise `TypeError` now (deprecated in
   3.0). Use the explicit forms:
   ```ruby
   define_method(:m, :sym)          # TypeError
   define_method(:m, :sym.to_proc)  # ok
   define_method(:m) { |x| ... }    # ok (block form)
   m = method(:sym)                 # ok
   ```
   (`&:symbol` to *proc* still works, e.g. `[1, 2].map(&:to_s)`.)
5. **`Struct.new` rejects duplicate member names.** `Struct.new(:x, :x)` →
   ArgumentError (was silently allowed).
6. **`Process::Status#&` and `Process::Status#>>` removed** (deprecated 3.3).
7. **Popen/open with a leading-pipe shell string no longer works as a pipe.**
   `IO.popen("| cmd")` and `Kernel#open("| cmd")` no longer treat the leading `|`
   as "pipe to stdout" — `IO.popen` feeds the raw string to `sh` (syntax error),
   and `Kernel#open` treats it as a literal filename (`Errno::ENOENT`). Use the
   array form (no shell): `IO.popen(["cmd", "-x", "arg"])`.
8. **Full `CGI` is being unbundled — only `cgi/escape` is guaranteed.**
   `cgi/escape` (CGI.escape, CGI.unescape, CGI.escapeHTML…) is always present.
   Per spec the full CGI left the default gems — prefer `cgi/escape`, which
   stays in the build. Install the full `cgi` gem only if a real HTML-parse need
   truly arises.
9. **`Set` is now a core class** (always available); `set.rb`/`sorted_set.rb` and
   `SortedSet` are removed. `Pathname` is also core now.
10. **`Net::HTTP` no longer auto-sends**
    `Content-Type: application/x-www-form-urlencoded` for body requests. Set it
    explicitly if a server needs it.
11. **Ractor API reshaped** by the new `Ractor::Port`: `Ractor.yield`,
    `Ractor#take`, `Ractor#close_incoming`, `Ractor#close_outgoing` are **gone**;
    use `Ractor::Port`/`Ractor::Sender`/`Ractor::Receiver`. Don't spawn Ractor code
    unless the task needs it.
12. **`ObjectSpace._id2ref` is deprecated** — avoid it in new code.

## Gotchas (read every time)

- **Don't assume a method exists just because it existed in Ruby 3.** Verify
  against `references/breaking_changes.md` or `"$RUBY" -e 'p.respond_to?(:x)'`.
- **`frozen_string_literal: true` is the norm in most Ruby codebases.** String
  literals are frozen; `"x" << "y"` raises `FrozenError`, and you must use
  `"x".dup << "y"` or `+"x"` to mutate/copy. When editing a file, keep its magic
  comment as-is.
- **Sorbet (Homebrew-specific).** Many Homebrew files are `# typed: strict` and
  carry `sig {}`. Keep/`sig {}` and preserve the existing `# typed:` level —
  don't loosen it. Full Sorbet layout lives in `homebrew-scripting`.
- **Numbered parameters (`_1`, `_2`, and `it`)** are fine and stable; but
  `Binding#local_variables` no longer sees numbered parameters.
- **`Array#sum` still takes an init as its first positional arg**, but the init
  type must match (e.g. `[[a,b]].sum("")` needs string init, not integer).
- **`nil.to_a` / `nil.to_h` work as *explicit* calls** — only the *implicit*
  conversions (via `map`/`select`/`to_h`/`Hash[]`) were removed. Don't remove
  explicit `nil.to_a` unless you mean to.
- **`ruby -c` is parse-only.** It passes syntactically-valid-but-semantically-wrong
  code; the runtime checks (with `-w` + `syntax_suggest`) are what catch removed
  methods. Always run the file, not just `-c`.

## Where to find more depth

- `references/breaking_changes.md` — the authoritative Ruby 3.x → 4.0 removals
  list (the reason this skill exists). Read this whenever a method "suddenly"
  raises.
- `references/syntax.md` — Ruby 4 syntax & idioms cheatsheet: literals, strings,
  patterns, keyword args, `it`/numbered params, endless methods, case/match,
  lambdas/blocks, modules.
- `references/core_methods.md` — Hash / Array / Enumerable / String / Struct /
  IO behavior in Ruby 4, with the 4.0-specific gotchas on each.
- `homebrew-scripting` (separate skill) — the Homebrew side: Sorbet `sig {}`,
  `# typed:` levels, frozen-string, YARD docs, layout, and how to run brew's own
  Ruby tests. Reach for it when editing files inside Homebrew, or when you want
  idiomatic copy-paste patterns (see `homebrew-scripting/examples/correct.rb`).
