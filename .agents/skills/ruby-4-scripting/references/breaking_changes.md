# Ruby 3.x → 4.0: Breaking / Removed Features

Authoritative source: Ruby 4.0 release notes
(`ruby-lang.org/en/news/.../ruby-4-0-0-released/`), cross-checked against the
real interpreter — resolve the exact path dynamically, don't hardcode the
patch, and assert it's major 4:

```bash
export RUBY="$(command -v ruby || echo ruby)"
"$RUBY" -e '...'
```

If anything below contradicts the interpreter, **the interpreter wins** — verify
with a one-liner. Every entry here was confirmed on the current Ruby 4.x unless
noted.

## Language semantics

### 1. `nil` no longer implicitly calls `to_a` / `to_h`  ⚠️ most common
Before 4.0, `nil` duck-typed as an empty collection: `nil.map`, `nil.select`,
`nil.first`, `nil.each`, `nil.to_h` all worked by calling `nil.to_a` / `nil.to_h`.
In 4.0 these **raise `NoMethodError`**, and `Hash[[nil, 1]]` raises
`ArgumentError`.

```ruby
nil.map { |x| x }   # NoMethodError (was [])
nil.select { |x| x } # NoMethodError
nil.first            # NoMethodError
nil.to_h             # NoMethodError
Hash[[nil, 1]]       # ArgumentError: wrong element type nil (was {nil => 1})
```

Fix: handle nil explicitly, or call `nil.to_a` / `nil.to_h` on purpose. Don't
rely on the implicit conversion.

### 2. `Hash.new` mutable default shares ONE object
```ruby
h = Hash.new([])
h[:a] << 1
h[:b]   # => [1]  ← same array leaked in
```
Use a block default instead:
```ruby
h = Hash.new { |hash, key| hash[key] = [] }
```
(`Hash.new({})` still "works" but is a footgun — prefer the block.)

### 3. Keyword args strictly separated from positional (Ruby 3.0, still enforced)
```ruby
def f(a:); a; end
f(1)          # ArgumentError: required keyword: a
def g(a); a; end
g(a: 1)       # ArgumentError: got keyword
```

### 4. Symbol → `Method` conversion removed
`define_method(:name, :symbol)` and other symbol-to-method conversions now raise
`TypeError` (deprecated in Ruby 3.0, removed in 4.0).
```ruby
define_method(:m, :sym)   # TypeError: Symbol, expected Proc/Method/UnboundMethod
define_method(:m, :sym.to_proc)  # ok
define_method(:m) { |x| ... }    # ok (block form)
m = method(:sym)          # ok
```
(`&:symbol` → *proc* still works: `[1, 2].map(&:to_s)`.)

### 5. `Struct.new` rejects duplicate member names
```ruby
Struct.new(:x, :x)   # ArgumentError: duplicate member: x
```

### 6. `Process::Status` operators removed
`Process::Status#&` and `Process::Status#>>` (deprecated 3.3) are gone.

## IO / process spawning

### 7. Leading-pipe `popen`/`open` no longer pipes (⚠️ common in old code)
The leading `|` shell-string form no longer means "pipe". `IO.popen("| cmd")`
feeds the raw string to `sh` (syntax error) and `Kernel#open("| cmd")` treats it
as a literal filename (`Errno::ENOENT`). Use the **array form** so no shell is
involved:
```ruby
IO.popen("| cmd -x")          # broken — no longer pipes
Kernel#open("| cmd")          # broken — treated as filename
IO.popen(["cmd", "-x", "arg"]) # correct, no shell
IO.popen(["bash", "-c", "cmd -x"]) # correct only if you truly need a shell
```

## Stdlib

### 8. `CGI` — only `cgi/escape` is guaranteed
```ruby
require "cgi/escape"
CGI.escape("a b")      # ok
CGI.escapeHTML("a<b")  # ok
```
Per spec the full `CGI` is being unbundled from the default gems — prefer
`cgi/escape`, which stays in the build. Install the full `cgi` gem only if a
real HTML-parse need truly arises.

### 9. `Set` / `Pathname` are now core classes
```ruby
require "set"   # Set is core now (still works); SortedSet / sorted_set.rb removed
require "pathname"
```

### 10. `Net::HTTP` removed default Content-Type
For POST/PUT with a body, `Net::HTTP` no longer auto-sets
`Content-Type: application/x-www-form-urlencoded`. Set it explicitly if the
server requires it.

## Ractors (Ruby 4.0 reshaped the API)

`Ractor::Port` replaced the old send/receive duo. The following are **removed**:
```ruby
Ractor.yield          # removed
Ractor#take           # removed
Ractor#close_incoming # removed
Ractor#close_outgoing # removed
```
Use `Ractor::Port` (`#send`/`#receive`/`#<<`/`#close`/`#closed?`), plus
`Ractor#join`/`#value` to wait, and `Ractor.shareable_proc`/`shareable_lambda` to
share procs.

## Misc

- `ObjectSpace._id2ref` is **deprecated** — avoid in new code.
- Backtrace format changed: internal frames are hidden (cosmetic, not a bug).
- `rb_path_check` removed (C API only — irrelevant to Ruby-level code).

## New (optional) 4.0 features you may now use safely

These are additive — fine to use, not required:
```ruby
Enumerator.produce(1, size: Float::INFINITY, &:succ)  # produce accepts size:
[1,2,3].find { |x| x > 1 }    # Array#find override (faster than Enumerable#find)
[1,2,3].rfind { |x| x < 3 }   # Array#rfind (efficient reverse find)
"a b c".strip(with_whitespace: true) # strip accepts selectors
class C; def instance_variables_to_inspect = [:@x]; end; C.new.inspect
# Kernel#inspect now honors #instance_variables_to_inspect

# Line continuation for logical operators (fluent-dot style) now works:
if a
  && b
  && c
    ...
end

# `it` numbered parameter (stable since 3.4):
[1,2,3].map { it + 1 }   # == { |x| x + 1 }
```
