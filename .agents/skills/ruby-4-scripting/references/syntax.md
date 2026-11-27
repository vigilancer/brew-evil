# Ruby 4 Syntax & Idioms Cheatsheet

Standard Ruby — nothing exotic in 4.0. Reference for getting the form right the
first time. All verified on the current Ruby 4.x.

## Files & comments
```ruby
# frozen_string_literal: true

# single-line comment
=begin
  block comment (inline is preferred)
=end
```

> Sorbet `# typed:` levels and `sig {}` are a Homebrew concern — see the
> `homebrew-scripting` skill.

## Literals
```ruby
i = 42
f = 3.14
big = 10**100            # Bignum, unbounded
s = "double"
s2 = %q{literal %q inside}   # parenthesized, no #{} / \' interpolation
arr = [1, 2, 3]
hsh = { a: 1, b: 2 }              # symbol keys shorthand (Ruby 3.1+, stable)
hsh2 = { "a" => 1 }
key = :sym
hsh3 = { "key" => value }
rng = 1..10              # inclusive
rng2 = 1...10            # exclusive
nil
true / false
```

## Strings (frozen under the magic comment)
```ruby
"hello #{name}"          # interpolation
"hello \n \t"            # escapes
%w[a b c]                # => ["a","b","c"]
%w{ a\ b c }             # => ["a b", "c"]
"line1\nline2"           # single-quoted = literal, NO interpolation/escapes
"a" + "b"                # concat
"a" * 3                  # => "aaa"
"a" << "b"               # MUTATES → FrozenError when frozen; use .dup first
+"x"                     # dup a literal
"x".freeze               # freeze explicitly
```

## Symbols / keywords
Symbols are not keywords: `:def`, `:if`, `:class` are valid. `->` is a lambda
operator.

## Method definition & args
```ruby
def greet(name, opts = {})
  "Hi #{name}"
end

def with_kwargs(name:, greeting: "Hi")
  "#{greeting} #{name}"
end

def with_block(name)
  yield name
end
with_block("x") { |n| puts n }

def chained(a, b) = a + b        # endless method (Ruby 3.0+, stable)
double = ->(n) { n * 2 }         # lambda
square = -> n { n * n }          # lambda, parens optional
```

## Blocks, yield, & passing blocks
```ruby
[1,2,3].each { |x| puts x }
[1,2,3].map { |x| x * 2 }
[1,2,3].each do |x|
  puts x
end

def run(&blk)
  blk.call(42)            # call the Proc
  yield 42                # or yield
end
```

## Keyword vs positional — keep them separate
```ruby
# calling
greet("a")                       # positional
with_kwargs(name: "a")           # keyword
with_kwargs("a")                 # positional
run { |x| x }                    # block

# defining
def f(a, b = 1, *rest, key:, **opts, &blk)
```

## `it` and numbered parameters
```ruby
[1,2,3].map { _1 + 1 }   # _1, _2 ...
[1,2,3].map { it + 1 }   # `it` (Ruby 3.4+, stable) — same thing
# NOTE: numbered params are invisible to Binding#local_variables
```

## Control flow
```ruby
if cond
  ...
else if other
  ...
else
  ...
end

unless cond
  ...
end

case n
when 1..10 then "small"
when 20    then "twenty"
else            "big"
end

# pattern matching (Ruby 3.x, stable)
case point
in [x, y]           then "array"
in { x: 1 }         then "hash"
in Integer          then "int"
else                    "other"
end

expr => var          # standalone pattern match
[1, 2] => [a, b]     # a=1, b=2
```

## Loops
```ruby
1.upto(3) { |i| puts i }
(1..3).each { |i| }
while cond
  ...
end
until cond
  ...
end
break, next (redo = restart current iteration), return from method
```

## Exception handling
```ruby
begin
  ...
rescue SpecificError => e
  ...
rescue
  ...               # catches StandardError
ensure
  ...               # always runs
end

raise "message"
raise ArgumentError, "bad"
raise SomeError.new("msg")
```

## Modules & classes
```ruby
module M
  class Foo
    def initialize(@x)   # ivar shorthand (Ruby 2.7+, stable)
    end

    private

    def secret; end

    public
  end
end

class Sub < Base
  include Enumerable
  extend ActiveSupport::Concern
end
```

## Symbols as methods / send
```ruby
obj.send(:method_name, args)
obj.public_send(:public_only)   # preferred over send
:mymethod.to_proc               # => proc (still valid)
&:mymethod                      # converts a symbol to a proc at call site
[1,2,3].map(&:to_s)             # classic idiom, still works
```

## Freeze & dup
```ruby
"a".frozen?          # true under magic comment
x = "literal"
y = x.dup            # mutable copy
z = +"literal"       # dup literal in one step
```
