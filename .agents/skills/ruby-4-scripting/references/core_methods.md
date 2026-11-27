# Core Library Methods in Ruby 4 (with 4.0 gotchas)

Quick reference for the classes most likely to bite. Behaviors marked ⚠️ changed
or are footguns in Ruby 4. All verified on the current Ruby 4.x.

## Hash

```ruby
h = { a: 1 }
h[:a]                 # => 1
h.fetch(:a, "def")    # => 1 / "def" if missing
h.fetch(:z) { |k| ... }   # block form
h.key?(:a)            # membership
h.merge(b)            # new hash
h.merge!(b)           # mutate
h.update(b)           # alias of merge!
h.reject { |k,v| ... } # new hash without matching
h.reject! { |k,v| ... }# mutate (returns nil if nothing removed) — beware!
h.default = x         # default for missing keys (single value)
```

⚠️ **Default-value footguns (see breaking_changes #2):**
```ruby
Hash.new({})          # works but shares ONE hash — avoid
Hash.new([])          # shares ONE array — avoid
Hash.new { |hash, key| hash[key] = default }   # correct block form
h = {}; h.default = 0  # set default after creation
```

⚠️ **`nil` coercion gone (breaking_changes #1):** `Hash[[nil, 1]]` raises.

## Array

```ruby
a = [1, 2, 3]
a[0], a[-1]           # index / last
a.first, a.last
a.push(x) / a << x
a.pop
a.unshift(x) / a.shift
a.concat([4, 5])      # append many
a + [6]               # new array
a * ","               # join → "1,2,3"
a.join(",")           # same, preferred
a.map { |x| x * 2 }
a.select { |x| x.even? }
a.reduce(0) { |acc, x| acc + x }
a.sum                 # sum of elements
a.sum(0)              # sum with explicit init (first positional) — 4.0 still OK
a.include?(x)
a.flatten             # flatten (nil.to_a no longer used implicitly)
a.uniq
a.sample
a.zip([1,2])
a.product([1,2])
a.reverse
a.sort_by { |x| -x }
a.each { |x| ... }
```

New in 4.0 (optional): `Array#find` override and `Array#rfind` (efficient
reverse-find, alternative to `array.reverse_each.find`).

⚠️ `nil` in collectible contexts: `[nil, 1].compact` works (compact is explicit),
but anything relying on `nil.to_a` is broken.

## Enumerable

```ruby
enum.collect / map
enum.select / reject
enum.find { |x| ... }   # first match (or nil)
enum.first(n)           # first n
enum.reduce(:+)
enum.sum                # still takes init as first positional arg
enum.count { |x| ... }
enum.any? { |x| ... } / enum.all? { |x| ... } / enum.none?
enum.min / enum.max / enum.minmax
enum.group_by { |x| ... }
enum.chunk { |x| ... }
enum.with_index
enum.each_with_object({}) { |x, acc| ... }
enum.lazy             # lazy enumerator
enum.to_a / enum.to_h / enum.to_set
enum.member?(x) / enum.include?(x)
```

⚠️ `nil` no longer responds to `map`/`select`/`find` — a `nil` enumerator
argument or value raises NoMethodError.

## String

```ruby
s = "abc"
s.length / s.size
s[0], s[1..2]
s.upcase / s.downcase / s.capitalize
s.strip / s.rstrip / s.lstrip
s.include?("b")
s.start_with?("a") / s.end_with?("c")
s.replace("xyz")
s.gsub(/a/, "b") / s.sub(/a/, "b")
s.split(/,/)
s.chars / s.bytes / s.lines
s.reverse
s + other
s * 3
s.interpolate?        # (Ruby 3.4+) does the string contain #{} interpolation
s.bytesize            # byte length (!= length when multibyte)
```

Ruby 4.0: `strip`/`lstrip`/`rstrip` now accept `*selectors` (e.g.
`strip(with_whitespace: true)`). Unicode updated to 17.0.

⚠️ Under `frozen_string_literal: true`, mutating `"x" << "y"` or
`"x".upcase!` raises `FrozenError` — use `.dup` / a fresh local.

## Struct

```ruby
Point = Struct.new(:x, :y)
p = Point.new(1, 2)
p.x
p.x = 5
Struct.new(:x, :y, keyword_init: true)   # Struct.new(x: 1, y: 2)
```

⚠️ Duplicate member names raise (breaking_changes #5): `Struct.new(:x, :x)`.

## IO / Process

```ruby
IO.popen(["cmd", "arg"]) { |io| io.read }   # array form — no shell (4.0 required)
IO.read("f") / IO.write("f", "data")
File.read("f") / File.write("f", "data")
File.open("f", "r") { |f| f.read }
File.readlines("f")
open("/dev/null") { |f| }                   # no leading-pipe shell form in 4.0
```

⚠️ Leading-pipe shell strings removed (breaking_changes #7): use the array form,
or `IO.popen(["bash", "-c", "cmd"])` when a shell is genuinely needed.

## Set / Pathname (now core)

```ruby
require "set"
{1,2,3}.each { |x| }         # brace-set literal
Set[1,2,3]
s.add(x) / s.include?(x) / s.to_a

require "pathname"
Pathname.new("/a/b").basename   # => "b"
Pathname.new("/a/b").dirname    # => "/a"
```

⚠️ `SortedSet` / `sorted_set.rb` removed (breaking_changes #9).
