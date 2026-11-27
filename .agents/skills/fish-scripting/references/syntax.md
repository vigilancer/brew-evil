# Fish Syntax — Reference (authoritative, fish 4.9.3)

Deep reference for the language. The canonical source is the local docs:
`/usr/local/Cellar/fish/4.9.3/share/doc/fish/language.html` and the
`cmds/*.html` files. This file distills only what matters for **writing
scripts** (prompt, completions, keybindings, abbreviations, and terminal
stuff are intentionally excluded).

## 1. Tokens, commands, separators

- A command is `commandname arg1 arg2 ...`. Everything is a command, including
  control flow (`if`, `for`, `while`, `switch`, `begin`, `function`).
- Words are separated by **spaces**. A command ends on a newline or a `;`.
  Multiple commands per line: `cmd1 ; cmd2`.
- Switches/options start with `-` or `--` (e.g. `--help`, `-r`).
- `#` starts a comment to end of line. **No multiline comments** — prefix each
  line with `#`.

## 2. Quotes and escaping

| Quote        | `$var` / `$(cmd)` | `\n` etc. | Notes |
|--------------|-------------------|-----------|-------|
| `'single'`   | **no**            | no        | Literal. Only `\'` and `\\` are special. |
| `"double"`   | **yes**           | yes       | Expands vars, command subs, `{$v}`, and `\n \t \xHH \uXXXX`. |

- Whitespace inside quotes does not split arguments: `rm "my file.txt"` is one
  argument.
- Escapes outside quotes: `\n \r \t \a \e \f \v \xHH \ooo \uXXXX \UXXXXXXXX \cX`.
- Escaped special chars: `\ $ \* \? \~ \# \( \) \{ \} \[ \] \< \> \& \| \; \"`.
- `\ ` (backslash-space) keeps the space from splitting a token.
- Backslash-newline is a line continuation.
- To use a literal comma or brace list, quote it: `{,, /usr }` is special;
  `'{,}'` is literal.

## 3. Parameter expansions (in order)

Order inside a token: **command substitution → variable expansion → brace
expansion → wildcard expansion → tilde expansion** (right-to-left; nested from
inside out).

- **Variable:** `$HOME`. Split a name from text with `{$var}` or quotes:
  `echo "{$var}s"`.
- **Command substitution:** `$(pwd)` or bare `(pwd)`. Not backticks.
- **Brace:** `echo input.{c,h,txt}` → `input.c input.h input.txt`.
  `cp file {,.bak}` → `cp file file file.bak`. Empty braces `{} ` are literal.
- **Wildcard / glob:** `*` (any chars except `/`), `**` (descends into
  subdirs; as a lone segment may also match zero times), `?` (single char,
  deprecated). Sorted case-insensitively, natural (numeric) order. Hidden files
  only match if the pattern has a dot in that spot. Never expands to `.`/`..`.
- **Tilde:** `~/bin`, `~root` → home dir.

### Glob failure behavior
- Most commands: if a glob matches nothing, the command is **not run** and
  `$status` is non-zero (bash `failglob`).
- Exceptions (`set`, `count`, `for`, `path`, and var overrides): expand to
  nothing (bash `nullglob`).
- For programs that glob themselves (e.g. `apt install "ncurses-*"`), quote the
  pattern so fish doesn't try to expand it.

## 4. Lists, elements, slices

All variables are lists. Indices are **1-based**.

```fish
set fruit apple orange banana
echo $fruit[2]            # orange
echo $fruit[1..2]         # apple orange
echo $fruit[-1]           # banana
echo $fruit[-1..1]        # banana orange apple  (reversed)
echo ( seq 10 )[2..5]     # slice command-substitution output
echo ( seq 10 )[1 2 3]    # explicit indices
set -e fruit[1]           # erase one element
set fruit[2] peach        # replace one element
```
- Invalid index → silently nothing (not an empty string).
- Missing start index defaults to 1; missing end defaults to -1 (only as the
  first/last index expression).
- Variables as indices work for variable expansion but **not** inside command
  substitution: store first, then slice.
- Indirect (`$$name`) with slices: give every index up to the target:
  `$$name[1..-1][1..3]`.

## 5. Combining lists

- A string concatenated to a list applies to each element:
  `echo 1 $foo` where `$foo = x y z` → `1x 1y 1z`.
- Two lists cross-product: `$a$b`.
- **An empty list makes the whole token vanish**: `set c; echo {$c} word`
  prints a blank line. Quote to preserve: `echo "{$c} word"`. Same after command
  substitution — make the inner command emit a trailing newline or quote it.

## 6. Variable expansion & quoting variables

- Unquoted `$var` expands to each element as a separate argument. Empty → nothing.
- Quoted `"$var"` → exactly one argument: empty if unset/empty, one element if
  one element, elements joined by space (or `:` for PATH variables) if many.
- **Always quote variables passed to `test`** so a multi-element var doesn't
  become extra operands (see bash_migration gotchas).
- Variables can be run as a command: `$EDITOR file` (element-per-command;
  `set EDITOR "emacs -nw"` runs a single command named `emacs -nw`).

## 7. set — variables

```fish
set name value            # assign (value is a list)
set -l local  x 1 2       # local (current block)
set -f func  y            # function scope
set -g global  z          # session scope
set -U universal  u       # persisted across all sessions
set -gx EXPORTED val      # exported (for external commands)
set -e var                # erase
set -q var                # query existence (status 0 if set)
set -q var[2]             # query a specific element
set -a var item           # append
set -p var item           # prepend
```
- `set foo=bar` is wrong → sets `foo` to `=` and `bar`. Use `set foo bar`.
- **`set a x b y` does NOT create two variables.** The entire list `[x b y]`
  is assigned to `a` (`b`/`y` are treated as more values of `a`). To set
  several variables, use one `set` per variable:
  ```fish
  set --local min $argv[1]
  set --local max $argv[2]
  ```
- Exporting is a separate state from scope; exported vars are conventionally
  uppercase, non-exported lowercase.
- No-scope creation: inside a function it is function-scoped; at top level it is
  global. No-name-exists + no-scope → smallest existing scope is reused.

### Variable defaults (no `${x:-default}`)
```fish
# Reliable forms — use an `if not` guard:
if not set -q configdir
    set configdir ~/.config
end
```
- The idiom `set -q VAR or set VAR default` is **broken on one line** — the
  `or` branch silently never runs. It only works when split across lines:
  ```fish
  set -q VAR
  or set VAR default
  ```
- The `set -q X and set VAR $X or set VAR default` (C-style `&& … || …`)
  form is unreliable too (the middle term's success can skip the fallback).
  Prefer the `if not` guard.

## 8. Redirection, pipes, job control

- `< file` read from file. `<? file` read from file or `/dev/null`.
- `> file` (overwrite), `>> file` (append), `>? file` (noclobber).
- `2> err`, `2>> err`, `&> both` (stdout+stderr), `&>> both`.
- Arbitrary FDs: `N> fd`, `N>> fd`, `>&2` (dup to fd 2), `&-` (close fd).
- Pipe: `a | b`. FD pipe: `make 2>| less`. `&|` / `|&` pipe stdout+stderr.
- Order when combined: pipe first, then redirections left-to-right.
- Background: append `&` (only external commands, not functions).
- Process substitution: bash `<(cmd)` → `(cmd | psub)`. No `>(...)`.
- Redirect a block: `begin ... end > out.txt`.
- Command-substitution output limit is 1 GiB (`fish_read_limit`); over it, the
  whole command fails with `$status = 122`.

## 9. Control flow / blocks

Every block: `keyword ... end`. No `then`/`fi`/`do`/`done`.

```fish
if test ...            begin          for f in *            while cond
  ...                  echo hi          echo $f               echo loop
else if test ...       end              end                     end
  ...                                     (break / continue)
else                   switch (val)
  ...                   case pat ...   (each case = one block)
end                   case '*' ...     no fallthrough; first match wins
                    end
```
- `test` is a command; the condition ends after the first job. Combiners
  (`and`/`or`/`&&`/`||`) extend it and are lazy.
- `not` inverts: `if not grep -q x f`.
- `switch` cases take **wildcards that are globbed against the filesystem** at
  parse time; the first matching case runs, then control jumps out.
  `case '*'` is the default. Because the pattern is a real glob, a pattern
  that matches nothing (e.g. `case '-*'`, `case '*'` when no file does) raises
  **"No matches for wildcard"**. Test option-like strings with a `string
  match -r` inside an `if`, not a `case` glob.
- Note `case` patterns are NOT quoted: write `case --foo`, not `case '--foo'`.
- `until` does not exist — use `while not` / `while !`.
- `begin ... end` groups commands and gives a fresh variable scope; useful for
  redirection and isolation.

## 10. Functions

```fish
function name --description "text"
  ...
  return 0
end
```
- `$argv` holds arguments; `$argv[1]`, `count $argv`. No `$1`/`$@`.
- To wrap a command of the same name, call it with `command name` (or `builtin`).
- Define at top level, in a sourced file, or autoload from a `.fish` file named
  after the function on `$fish_function_path` (default
  `~/.config/fish/functions/`).
- Event handlers: `function h --on-event name ... end`,
  `--on-signal WINCH`, etc. Handlers must be loaded (not merely autoloaded) to
  activate.

## 11. Arithmetic — math

No `$(( ))`. Use `math`:
```fish
math $i + 1
math 5 / 2            # 2.5 (floats supported)
math '(5 + 2) * 4'    # quote to avoid glob/paren issues
math --scale=0 7 / 2  # integer output
```
Multiplication: use `*` (must be quoted/globbed away) or `x`. Functions like
`abs() sqrt() ln() cos 2 x pi` exist.

## 12. Status / error handling

- `$status` = exit status of last foreground job. Resets every job.
- `not cmd` inverts; `$pipestatus` = list of statuses in a pipe (`not` does not
  apply to it).
- No `set -e`. Patterns:
  ```fish
  cmd or die "failed"
  cmd && next        # lazy and
  if test $status -ne 0
    echo error; return 1
  end
  begin cmd1 cmd2 ... end   # block fails if any command fails (for `and`)
  ```
- `exit N` exits the script; `return N` returns from a function (also sets
  `$status`). `status current-commandline`, `status filename`, `status line-number`
  aid debugging.

## 13. Common pitfalls (verified against 4.9.3)

- **`echo -s` does not mean "silent" in fish 4.x.** `-s` means "do not
  separate arguments with spaces", so `echo -s hello world` prints `helloworld`.
  Use it deliberately to join escape codes, but never for multi-word messages.
  For colored output use three statements so spaces are preserved:
  ```fish
  set_color red; echo "the message"; set_color --reset
  ```
- **`string match` prints the matched input by default** (like `grep`). In a
  condition it still prints, so add `-q` to silence it:
  ```fish
  if string match -q -r '^-' -- "$opt"   # correct
  # string match -r '^-' -- "$opt"       # WRONG: prints the match too
  ```
- **`test` misparses a trailing `-` when combined with `--`.** `test $opt = -- -`
  fails with "Expected a combining operator". Check each target separately:
  ```fish
  if test $opt = --
    ...
  else if test $opt = -
    ...
  end
  ```
- **`set_color default` is not a valid color.** To emit "no color", skip
  `set_color` entirely (only emit it when a color is actually set).

## 14. Feature flags (compatibility)

fish stages breaking changes as opt-in flags (`status features`). A script that
must run on old fish can gate behavior, but modern scripts assume the defaults
for the installed version (4.9.x): `^` is gone (use `2>`), `?` is a normal char
(unless the flag is off), `string replace -r` needs fewer escapes, `&` inside a
token doesn't background, `test` requires an argument, etc. Match flags to the
target fish version to avoid surprises.
