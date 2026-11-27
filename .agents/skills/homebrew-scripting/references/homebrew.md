# Homebrew Ruby Conventions

When editing files **inside Homebrew** (`$(brew --prefix)/Library/Homebrew`), match
the existing style so your diff looks native and passes brew's own checks.

## File header (preserve!)
Almost every Homebrew `.rb` file starts with these magic comments — **never strip
or downgrade them** when editing:
```ruby
# typed: strict            # Sorbet strictness level. 2170+ files use `# typed:`
# frozen_string_literal: true
```
- Keep `# typed: <level>` exactly as it is in the file. `strict` is the common
  top level; don't loosen a file to `strong`/`false` unless asked.
- Keep `# frozen_string_literal: true`; don't add/remove it.

## Sorbet type signatures
1032+ Homebrew files carry `sig { ... }` on methods. Add/keep them:
```ruby
sig { params(name: String).returns(String) }
def greet(name)
  "Hi #{name}"
end

sig { params(n: T.non_nil_integer).returns(T.nilable(T.non_nil_integer)) }
def half(n)
  n.zero? ? nil : n / 2
end
```
Common Sorbet helpers used in Homebrew: `T.nilable(T)`, `T.nonnil_integer`,
`T.any(...)`, `T.let(expr, T)`, `T.untyped`, `T.bind(self, OtherClass)`,
`T.reveal_type(...)`. A method violating its `sig` fails `brew`'s type-check CI
even when it runs fine — so keep types honest.

## Layout & style
- **2-space indentation.** No tabs.
- `snake_case` methods/variables, `CamelCase` classes/modules, `UPPER_SNAKE`
  constants.
- YARD-style comments (`#   ...`) with `@param`, `@return`, `@see`, examples in
  `>`-quoted blocks — match the surrounding doc style when you add comments.
- Prefer explicit over clever; Homebrew values readable, reviewer-friendly code.
- Prefer the array form of `popen`/`open` (no shell) — matches modern Homebrew.
- Use `require "..."` / `require_relative` the way neighbors do; Homebrew uses a
  `Bundler.require`-style load path, so top-level classes are usually available.

## Frozen-string footguns (because of the magic comment)
```ruby
x = "literal"      # frozen
x << "!"           # FrozenError
x.dup << "!"       # ok
+"literal"         # dup in one step
s.upcase!          # FrozenError on a literal; fine on a non-frozen local
```

## How to test on the brew Ruby
```bash
# Resolve dynamically (don't hardcode the patch); this file keeps it short.
export BREW_RUBY="$(brew config | awk '/Homebrew Ruby:/{print $NF}')"
"$BREW_RUBY" -c path/to/file.rb                 # syntax
RUBYOPT=-rsyntax_suggest "$BREW_RUBY" -w path/to/file.rb   # run + warnings
```

If the task is to run Homebrew's own suite rather than a standalone snippet:
```bash
brew tests        # or: brew test-bot / bundle exec rake, depending on the task
```
(Only run these if the actual task calls for them — the skill's job is producing
correct Ruby, not driving the full suite.)

## Quick self-check before finishing
- [ ] Magic comments (`# typed:`, `# frozen_string_literal:`) preserved/untouched.
- [ ] New methods carry a `sig {}` matching the file's Sorbet style.
- [ ] No removed Ruby 4 methods (see `breaking_changes.md`).
- [ ] Strings that must mutate use `.dup` / are created fresh.
- [ ] `ruby -c` green AND the file runs under `RUBYOPT=-rsyntax_suggest ... -w`.
