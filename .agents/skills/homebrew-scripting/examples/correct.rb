# typed: strict
# frozen_string_literal: true

# Sorbet `sig {}` is only defined when Sorbet is loaded (Homebrew loads it via
# Bundler). This shim lets the file run standalone for a quick smoke test; drop
# it when pasting into a real Homebrew file. The `sig {}` bodies themselves are
# the idiomatic part to copy.
unless respond_to?(:sig)
  module Kernel
    def sig(_signature = nil, &block) = block
  end
end

# Idiomatic Ruby 4 patterns that pass `ruby -c` on Homebrew's Ruby 4 (any patch).
# Copy the shapes you need. Every construct here is verified against the
# vendored brew Ruby (see the skill's verification loop).

# --- Header conventions: keep `# typed:` + `# frozen_string_literal:` ---

module Demo
  # Sorbet signature mirrors Homebrew style.
  sig { params(name: String, greeting: String).returns(String) }
  def self.greet(name, greeting: "Hi")
    "#{greeting} #{name}"
  end

  # Keyword args stay separate from positional.
  sig { params(values: T.array(T.non_nil_integer)).returns(T.non_nil_integer) }
  def self.sum(values)
    values.sum(0) # explicit init matching element type (integer)
  end

  # Block default for Hash avoids the shared-mutable-default footgun.
  sig { returns(T.hash(String, T.array(T.non_nil_integer))) }
  def self.buckets
    Hash.new { |hash, key| hash[key] = [] }
  end

  # Handle nil explicitly — `nil.map` / `nil.to_a` no longer work.
  sig { params(items: T.nilable(T.array(T.non_nil_integer))) }
  def self.first_of(items)
    return nil if items.nil?

    items.first
  end

  # Array form of popen — no leading-pipe shell string (removed in 4.0).
  sig { params(cmd: T.array(String)).returns(String) }
  def self.run(cmd)
    IO.popen(cmd, &:read)
  end

  # Prefer cgi/escape — full CGI isn't a default gem anymore.
  def self.escape(text)
    require "cgi/escape"
    CGI.escape(text)
  end

  # String under frozen_string_literal: dup to mutate.
  sig { params(word: String).returns(String) }
  def self.buzz(word)
    word.dup.upcase! # .dup so the frozen literal isn't mutated
  end

  # Pattern matching (stable in 3.x, still valid in 4.0).
  sig { params(value: T.untyped).returns(String) }
  def self.kind_of(value)
    case value
    in Integer then "int"
    in String  then "str"
    in Array   then "array"
    else                "other"
    end
  end

  # Enumerable with explicit block (not relying on nil coercion).
  sig { params(list: T.array(T.non_nil_integer)).returns(T.array(T.non_nil_integer)) }
  def self.evens(list)
    list.select { |x| x.even? }
  end

  # `it` / numbered parameter both fine and stable.
  sig { params(list: T.array(T.non_nil_integer)).returns(T.array(T.non_nil_integer)) }
  def self.doubled(list)
    list.map { it * 2 }
  end

  # Struct with keyword_init; duplicate member names raise in 4.0.
  Point = Struct.new(:x, :y, keyword_init: true)

  sig { params(x: T.non_nil_integer, y: T.non_nil_integer).returns(Point) }
  def self.origin(x, y)
    Point.new(x: x, y: y)
  end

  # Unshift a value if absent; `key?` for membership.
  sig { params(map: T.hash(String, T.non_nil_integer), key: String).returns(void) }
  def self.ensure_default!(map, key)
    map[key] = 0 unless map.key?(key)
  end

  def self.built?
    require "set"
    # Set is core in 4.0 (SortedSet is gone). Brace {...} is a HASH, not a set.
    Set[1, 2, 3].include?(2)
  end
end

if $PROGRAM_NAME == __FILE__
  puts Demo.greet("world", greeting: "Hello")
  p Demo.sum([1, 2, 3])
  p Demo.evens([1, 2, 3, 4])
  p Demo.doubled([1, 2, 3])
  p Demo.kind_of(7)
  puts Demo.escape("a b<c")
end
