# string — text manipulation (the one tool you should reach for)

**Rule for scripts:** do all string work with the built-in `string` command.
Do **not** shell out to `sed`, `grep`, `awk`, `tr`, `cut`, or `expr` to slice,
search, replace, pad, or measure text. `string` is faster, has no quoting/piping
gotchas, exits with a meaningful status, and keeps everything inside fish.

`string` is the fish-native replacement for all of:
`${x#y}` / `${x%y}`, `${x/y/z}`, `${x^^}` / `${x,,}`, and `sed`, `grep`, `cut`,
`tr` for simple text work.

## Mental model

- `string` takes its input from the arguments **and/or** stdin (one STRING per
  line when piped). Most subcommands process **each input STRING independently**
  and print one result line per input.
- `-q`/`--quiet` suppresses output and instead sets `$status` (the grep-style
  "did it match" signal).
- Always pass `--` before a STRING that might start with `-` (e.g. a value that
  expands to `-n`), or it will be read as a flag.

## The subcommands

### Measure & transform
```fish
string length "hello"            # -> 5  (per input line)
string upper "abc"               # -> ABC
string lower "ABC"               # -> abc
string trim "  hi  "             # -> hi  (both ends, default: whitespace)
string trim --left "  hi  "      # -> hi
string trim --right "  hi  "     # ->   hi
string trim --chars "0" "00077"  # -> 77  (custom trim chars)
# pad default = padding on the LEFT (text right-aligned). No --left/-l flag.
string pad --width 5 "42"        # -> "   42" (padding left, default)
string pad --width 5 -r "42"     # -> "42   " (padding after the string)
string pad --width 5 -c 0 "42"   # -> 00042   (custom pad char)
string pad --width 7 -C "hi"     # -> "   hi  "  (centered; extra pad to left)
string repeat --count 3 "ab"     # -> ababab
```

### Slice
```fish
string sub --start 1 "hello"          # -> "ello"  (1-based; default start = 1)
string sub --start 2 --length 2 "hello" # -> "el"
string sub --end -2 "hello"           # -> "hel"  (negative = count from end)
string sub --start -3 "hello"         # -> "llo"
string shorten --max 10 "a long line" # -> "a long li…" (truncated to width incl. ellipsis)
```
`sub` indices are **1-based**, positive from the start, negative from the end.

### Match (search)
```fish
string match -- "prefix*" "$x"         # glob; matches against entire string
string match -r -- '^https://' "$url"  # regex
string match -q -- "pat" "$x"          # status only (0 = matched) — use in `if`
string match -r -q -- '[0-9]+' "$x"
string match -r -a -- '[0-9]+' "a1b22" # -a = ALL matches -> 1\n22
string match -r -n -- '[0-9]+' "a1b22" # -n = "1-based start<space>length" -> "2 1"
string match -r -e -- 'b.*d' "abcde"   # -e = print the WHOLE string if it matches
string match -r -g -- '(\w+)(\w+)' "abcd"  # -g = capture groups only
string match -r -i -- 'cat' "CAT"      # -i = ignore case
string match -v -- 'skip*' a b c       # -v = invert (print non-matches)
```
- Default PATTERN is a **glob** that must match the **entire** string.
- `-r` switches to regular expressions. Only the **first** match is shown unless
  `-a`. `-q` gives a status; `-n` gives position/length; `-e` prints the whole
  input; `-g` (regex) prints only the capturing groups.

### Replace
```fish
string replace "l" "L" "hello"   # -> heLlo   (first match in each input)
string replace -a "l" "L" "hello" # -> heLLo  (all matches)
string replace "a" "" "banana"   # remove "a": -> bnb
string replace -r '[0-9]+' '#' 'a1b22c333'  # regex, first match -> a#b22c333
string replace -r -a '[0-9]+' '#' 'a1b22c333'  # all -> a#b#c#
# -f/--filter: only replace AND print if the input matches the pattern
string replace -f -r '^[0-9]+$' 'NUM' '42' 'abc' '77'   # -> NUM\nNUM  (abc dropped)
```
- Literal replace is the default; `-r` for regex, `-a` for all matches, `-i` to
  ignore case. In regex replacements, `$1`/`${1}` are backreferences and `$0` is
  the whole match.

### Split & join
```fish
string split " " "a b c"       # -> a b c   (one line each)
string split -f 2 " " "a b c"  # -> b   (field 2, 1-based)
string split -f 2,3 "," "a,b,c,d"  # -> b\nc  (comma list of fields)
string split -r 1 " " "a b c"  # -r = from the right
string join + "a" "b" "c"      # -> a+b+c   (FIRST positional = separator)
string join -n "a" "" "b"      # -> ab   (-n drops empty inputs)
string join0 -- x y z          # -> x\0y\0z\0   (NUL-separated; pipe to `sort -z`)
```
- `split` `-f`/`--fields` is **1-based** (a comma list like `2,4`).
- For `join`, the first non-flag argument is the **separator** — always use `--`
  so a leading-`-` separator or value isn't eaten as a flag.

### Collect multiline output into one variable
```fish
# BAD: multiline output splits into one arg per line
set files (ls)            # many elements

# GOOD: collect into a single argument (trims trailing newlines)
set contents (cat file | string collect)
set contents (cat file | string collect --allow-empty)  # even if empty
set contents (cat file | string collect --no-trim-newlines)
```

### Escape / unescape (round-trip values)
```fish
string escape --style=script "$x"   # safe to feed back to eval
string escape --style=var "$x"      # safe as a variable name (hex-encodes)
string escape --style=url "$x"      # URL-encoding
string unescape --style=script "$e" # inverse (no --style=regex support)
```

## Cases: what you usually reach for → the `string` equivalent

| You would write (sed/grep/awk/tr/cut)        | Write this (fish `string`)            |
|----------------------------------------------|---------------------------------------|
| `echo "$x" | sed 's/a/b/'`                   | `string replace a b "$x"`             |
| `echo "$x" | sed 's/x//g'`                   | `string replace -a x "" "$x"`         |
| `echo "$x" | sed -E 's/[0-9]+/N/g'`          | `string replace -r -a '[0-9]+' N "$x"`|
| `echo "$x" | grep -q 'pat'`                  | `string match -q -- 'pat' "$x"` (glob) |
| `echo "$x" | grep -Eq 're'`                  | `string match -r -q -- 're' "$x"`     |
| `echo "$x" | grep -o 're'` (all matches)     | `string match -r -a -- 're' "$x"`     |
| `echo "$x" | cut -d' ' -f2`                  | `string split -f 2 ' ' "$x"`          |
| `echo "$x" | tr A-Z a-z`                     | `string lower "$x"`                   |
| `echo "$x" | tr a-z A-Z`                     | `string upper "$x"`                   |
| `${x^^}` / `${x,,}`                          | `string upper` / `string lower`       |
| `${x/y/z}`                                   | `string replace y z "$x"`             |
| `echo "$x" | wc -c`                          | `string length "$x"`                  |
| `printf '%04d' "$n"` (zero-pad)              | `string pad --width 4 -c 0 "$n"`      |
| `awk '{print $2}'` (one file of values)      | pipe the file into `string ...`       |
| `[[ $x == pat ]]` (bash glob test)           | `string match -q -- 'pat' "$x"`       |

**No direct `string` equivalent:** true character-level transliteration
(`tr abc xyz`) and string reversal (`rev`) aren't single commands — loop over
`string replace` for one-off char swaps, or use a small function to reverse.

## Gotchas

- **First `join` positional is the separator**, not a string. Use `--`:
  `string join -- + a b c`.
- **`string replace` changes each input line** and prints one line per input —
  feeding it a multi-line list produces a multi-line result, not one joined line.
- **Regex `-a` vs. default:** without `-a`, only the first match per input is
  replaced/printed (like default `sed`).
- **`sub`/`split -f` are 1-based**, not 0-based.
- **`match` glob must match the *whole* string** by default; use `-r` + anchors
  (`^…$`) or `.*` for partial regex matches.
- **`-n` on `match` prints "start length"**, not the matched text. Use `-q` for a
  status, `-a` for all matches.
- **Pipe into `string`**, don't build `$(echo "$x" | sed …)` — capture once and
  operate: `set x (somecmd | string trim)`.

## Where to go deeper

- Canonical source: `/usr/local/Cellar/fish/4.9.3/share/doc/fish/cmds/string.html`
  (and `*-sub.html` per subcommand).
- Built-in cheatsheet: `references/commands.md` → the `string` section.
- bash→fish conversions: `references/bash_migration.md`.
