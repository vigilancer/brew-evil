---
name: fish-scripting
description: >
  Write POSIX-free, syntactically correct fish shell (3.x/4.x) scripts and
  functions. Use when the user asks to write, fix, review, or convert a shell
  script to fish, or when a generated script uses sh/bash syntax ($VAR, backticks,
  $(( )), [[ ]], do/done, then/fi, heredocs, set -e, echo -e) and needs to be
  rewritten in fish. Also triggers on: "fish", "fishshell", "fish shell",
  "скрипт на fish", "напиши fish-скрипт", "конвертировать в fish", "fish .fish".
allowed-tools: Bash, Read, Write, Edit
---

# Fish Scripting — Write Correct fish Scripts First Time

fish is intentionally **not** POSIX/sh-compatible. Every mistake in a generated
script is almost always a bash/sh habit leaking through. This skill's job is to
guarantee the script comes out with **correct fish syntax from the first draft**,
using the authoritative fish 4.9.3 language (the local docs in
`/usr/local/Cellar/fish/<version>/share/doc/fish` match the live web docs).

## Workflow — do this in order

1. **Confirm the target.** The script is a `.fish` file run by `fish`, *not*
   `sh`/`bash`. If the user actually needs POSIX `sh`, do not use this skill.
2. **Write it directly in fish** from the mental model below — never draft in
   bash and "translate". Translation produces subtle bugs.
3. **Validate immediately** (see the verification loop below) before claiming it
   works.
4. If you are unsure about a command's options, read the local docs, not memory:
   `references/commands.md` summarizes them; the canonical source is
   `/usr/local/Cellar/fish/4.9.3/share/doc/fish/cmds/<name>.html`
   (e.g. `set`, `test`, `string`, `math`, `printf`, `read`, `functions`).

## Verification loop (mandatory before finishing)

Never claim a script is correct without running it. These are local, offline,
and catch the syntax/semantic errors this skill exists to prevent:

```bash
# 1. Syntax/formatting check. fish_indent exits non-zero on a syntax error
#    and prints the offending line. It also normalizes formatting.
fish_indent script.fash 2>&1   # typo-safe: use `script.fish`
fish_indent script.fish          # real usage; prints reformatted code
echo $?                          # non-zero => syntax error

# 2. Run it for real with no user config and no autoload pollution:
fish --no-config script.fish arg1 arg2

# 3. Optional: check the whole script parses by sourcing under a throwaway run.
fish --no-config -c 'source script.fish'
```

If validation fails, read the exact error, fix, and re-run. Loop until green.

## Mental model: "everything is a command"

fish has no special shell syntax keywords the way sh does. There are no
`then`/`fi`/`do`/`done`/`else if`-with-spaces. Everything is `command args`,
including control flow:

```fish
# sh/bash                              # fish
if [ -f x ]; then ...; fi              if test -f x   ... end
while true; do ...; done               while true  ... end
for f in *; do ...; done               for f in *    ... end
foo() { ... }                         function foo  ... end
case x in a) ...;; esac               switch x  case a ...; end; end
```

Every block starts with a keyword and ends with a single `end`. No `then`, no
second keyword. `until` does **not** exist — use `while not` / `while !`.

## The 12 rules that prevent 99% of errors

Apply these on every script. These are the exact bashisms that break in fish:

1. **No `$VAR` braces for arithmetic.** No `$(( i + 1 ))`. Use `math`:
   `math $i + 1`. For floats: `math 5 / 2` → `2.5`. Multiplication `*` must be
   quoted/escaped (`'*'` or `x`) because `*` is a glob.
2. **No backticks.** Command substitution is `$(cmd)` or bare `(cmd)`. Not
   `` `cmd` ``.
3. **No `[[ ... ]]`.** Use `test` or `[ ]`. `test` does **not** accept `==`;
   use `=`. `test` compares floats.
4. **No heredocs** (`<<EOF`). Use `printf '%s\n' a b`, a multi-line `echo "..."`,
   or a pipe: `echo "data" | somecommand`. For stdin-as-file, pipe to `source`
   or the command.
5. **No word splitting.** `$var` expands to its elements as-is. You rarely need
   to quote variables — but **do quote them for `test`** (see gotchas), because
   `test -n $var` with a 3-element var becomes `test -n a b c` = error.
6. **Variables are lists.** `set foo a b c` makes a 3-element list. To read the
   Nth: `$foo[3]`. To count: `count $foo` (there is no `$#`). Empty/unset
   variable expands to *nothing* (not an empty string) when unquoted.
   **Some variables are reserved and read-only** — do not use them as variable
   names. `$version` holds the running fish version (e.g. `4.9.3`) and
   `set version foo` errors with *"Tried to change the read-only variable
   'version'"*. Others in this class include `status`, `_`, `PWD`, `SHLVL`.
   If unsure whether a name is safe, try `set <name> x` and check `$status`.
7. **No `set -e`.** fish has no `set -e`. Handle errors explicitly: check
   `$status`, `and`/`or`, `if test $status`, or wrap with `begin ... and`.
8. **`set` semantics differ.** `set foo=bar` sets foo to `=` and `bar` (wrong).
   `set foo bar` sets foo to `bar`. Scope flags: `-l`/`-f`/`-g`/`-U`;
   export flags: `-x`/`-u`. There is no separate `declare`/`export`/`unset` —
   `set -e` erases.
9. **No `$1 $2 $@`.** Function/script args are in `$argv`; first is `$argv[1]`,
   count is `count $argv`. There is no positional auto-var.
10. **Quoting:** single `'...'` = literal (no expansion); double `'...'` =
    expand `$vars`, `$(cmd)`, `{$var}`, and escapes like `\n`. To embed a `$`
    literally use `\$` or single quotes.
11. **Combiners are lazy:** `and`/`or` (aka `&&`/`||`). `a and b` runs `b` only
    if `a` succeeded. Don't chain long `and`/`or` mixes — use `if`.
    **The one-line `set -q VAR or set VAR default` is broken** (the `or` branch
    never runs on one line). Use the multi-line form or a guard:
    ```fish
    if not set -q VAR
        set VAR default
    end
    ```
    Also: `echo -s` in fish 4.x means "do not separate args with spaces", not
    "silent".
12. **Arithmetic indexing starts at 1**, not 0. `seq 5` → `1 2 3 4 5`.

## Variable scope — pick the right flag

- `set -l` / `set --local` — current block. Default inside `for`/`if`/function.
- `set -f` / `set --function` — the whole function.
- `set -g` / `set --global` — the current session (use in config).
- `set -U` / `set --universal` — all sessions, persisted on disk.

Rule of thumb: **inside a function, use `-l` by default.** When unsure,
function-scoped. Exported (for external commands) → add `-x` and name it
UPPERCASE: `set -gx EDITOR vim`. A variable with no flag created *inside* a
function is function-scoped; created at top level it is global.

### A top-level `set -l` is **not** visible inside functions

A top-level `set -l` creates a variable local to the script's *main* block.
Functions run in their own scope and do **not** inherit it — inside a function
`$top_var` expands to empty. To let a function read a value set at top level,
use `set -g`:

```fish
set -l config_dir ~/.foo     # NOT seen by functions
set -g config_dir ~/.foo     # functions read it as $_config_dir
```

(Reversely, a top-level `set -g` *is* visible inside functions.)

### `set -q` / `set -ql` only checks *local* scope

`set -q VAR` queries only the current **local** scope — it does **not** walk up
to global or universal variables. To test whether a *global* exists, query that
scope explicitly: `set -q --global VAR`. Expanding `$VAR` *does* traverse the whole
scope chain, so to *read* a variable use `$VAR`, but to *test existence*
remember `set -ql` sees just the innermost scope. This trips up anyone porting
the `set -q VAR or set VAR default` idiom.

## Argument handling in scripts/functions

```fish
function greet
  # Robust option parsing (preferred over manual -h/--help handling).
  # `h/help` is a boolean flag; `n/name=` (trailing `=`) means --name takes
  # a value. `or return` MUST be on its OWN line: anything after `--` is the
  # arg list, so `or return` on one line would be parsed as a literal arg.
  argparse h/help n/name= -- $argv
  or return
  if set -ql _flag_help
    echo "greet [-h|--help] [-n|--name NAME] [NAMES...]"
    return 0
  end
  # _flag_name holds the --name value if given.
  set --local name "world"
  if set -ql _flag_name
    set name $_flag_name[-1]   # last --name= wins, like a shell flag
  end
  # $argv now holds only positionals (argparse already removed the options).
  for n in $argv
    echo "Hello, $name and $n"
  end
end
```

For real CLI tools prefer `argparse` (removes recognized options from `$argv`)
and `status` queries over hand-rolling. See `references/commands.md`.

## Reading input and output

- Read a line: `read -l response` (from stdin, printed to stdout — there is no
  default `$REPLY`). For a prompt:
  `read --nchars 1 -l response --prompt-str="y/n? "`
- Emitting: use `printf '%s\n' $item` (not `echo -e`). `echo` understands `\n`
  escapes when unquoted, but `printf` is portable and predictable.
- TTY checks: `isatty stdin`, `isatty stdout`.

## Redirection, pipes, process substitution

- `> file`, `>> file`, `2> err`, `&> both` (stdout+stderr), `<? file` (stdin or
  `/dev/null`), `|` pipe, `&|` / `|&` (pipe stdout **and** stderr).
- Background: append `&`.
- Process substitution: bash `<(cmd)` → fish `(cmd | psub)`. No `>()` equivalent.
- Redirect a whole block: `begin ... end > out.txt`.

## Control-flow conditionals — exact syntax

```fish
if test -f file
  echo yes
else if test -d file
  echo dir
else
  echo other
end

switch ( uname )
  case Linux    echo tux
  case Darwin   echo hexley
  case *        echo stranger
end

if not grep -q fish animals
  echo none
end

# test without 'if' using combiners:
set -q XDG_CONFIG_HOME and set configdir $XDG_CONFIG_HOME \
   or set configdir ~/.config
```

## String manipulation — use `string` (not sed/grep/awk)

**Rule for scripts:** do all text work with the built-in `string` command.
Never shell out to `sed`, `grep`, `awk`, `tr`, `cut`, or `expr` to slice,
search, replace, pad, measure, or case-transform text. `string` is faster, exits
with a meaningful status, and avoids quoting/piping gotchas. It covers
`${x#y}`, `${x%y}`, `${x/y/z}`, `${x^^}`/`${x,,}`, and the simple cases of
`sed`/`grep`/`cut`/`tr`.

Key facts:

- Operates on **each input STRING** independently and prints one line per input.
  So feeding it a multi-line value yields a multi-line result.
- `-q`/`--quiet` suppresses output and sets `$status` (the grep-style test).
- Always pass `--` before a STRING that might start with `-`.

```fish
string length "$x"                 # size (per input line)
string upper "$x" / string lower "$x"   # ${x^^} / ${x,,}
string trim --left --right "$x"    # strip whitespace; --chars '0' for custom
string sub --start 2 --length 3 "$x"  # 1-based; negative index = from the end
string replace -a 'l' 'L' "$x"     # all 'l' -> 'L'  (literal; use -r for regex)
string replace -r -a '[0-9]+' '#' "$x"
string match -r -q -- '^https://' "$url"   # glob by default; -r for regex
string match -r -a -- '[0-9]+' "$x"        # all matches
string split -f 2 ' ' "$x"         # field 2 (1-based); 2,3 for a list
string join -- + a b c             # FIRST positional is the separator
# multiline output into ONE variable arg:
set contents (somecmd | string collect)   # see references/string.md
```

A worked cases table (`sed`/`grep`/`awk`/`cut` → `string`) and per-subcommand
details live in `references/string.md`.

## Bash → fish cheat sheet (quick memory aid)

| bash / sh                          | fish                                  |
|------------------------------------|---------------------------------------|
| `$VAR`, `${VAR:-default}`          | `$VAR`, `{$VAR}`, or `if not set -q VAR; set VAR default; end` |
| `` `cmd` ``                        | `$(cmd)` or `(cmd)`                   |
| `$(( a + b ))`                     | `math $a + $b`                        |
| `[[ $x == y ]]`                    | `test "$x" = "$y"` / `string match -q -- y $x` |
| `[ -f file ]`                      | `test -f file` (same)                 |
| `do` / `done` / `then` / `fi`      | removed; use `end`                    |
| `EOF` heredoc                      | `printf '%s\n' a b` / pipe / multi-line `echo` |
| `set -e`                           | check `$status`, `and`/`or`, `if`     |
| `$1 $@ $#`                         | `$argv[1]`, `$argv`, `count $argv`    |
| `echo -e "a\tb"`                   | `printf '%s\t%s\n' a b` / `echo a\tb` |
| `foo(){ ... }`                     | `function foo ... end`                |
| `local x`                          | `set -l x`                            |
| `export X=1`                       | `set -gx X 1`                         |
| `unset X`                          | `set -e X`                            |
| `$( )` subshell                    | not supported; use `set -l` scope or `fish -c` |
| `arr[0]`                           | `$list[1]` (1-based)                  |
| `{1..10}`                          | `( seq 1 10 )`                        |

Full conversion table, deeper explanations, and idioms live in
`references/bash_migration.md`.

## Gotchas (read every time)

- **`test` + unquoted variable = classic bug.** `test -n $MANPATH` with an
  unset var runs `test -n` (checks if the literal `-n` is non-empty → true).
  Always quote: `test -n "$MANPATH"`. Same for `-z`, `-eq`, etc.
- **`test` does not accept `==`; use `=`.** And no `[[ ]]` at all.
- **Empty list unquoted disappears from a token.** `echo {$unset} word` prints
  just a blank line. Quote to keep the suffix: `echo "{$unset} word"`.
- **Glob fails the command if nothing matches** (like bash `failglob`) for most
  commands — but `set`, `count`, `for`, and `path` treat it as empty (like
  `nullglob`). So `set files *.foo` is safe even if none exist; `ls *.foo` will
  error. To test, `if count ( ls *.foo ) >/dev/null`.
- **Globs don't expand inside variables.** `set foo "*"; echo $foo` prints the
  literal `*`, not files. Quote differently or use `string match`.
- **No `&&`/`||` short-circuit chains for multi-step "on failure do X and Y".**
  They execute step-by-step. Use `if not ...; ...; end`.
- **`$status` resets after every job.** Capture it immediately if you need it.
  `$?` does not exist — use `$status`.
- **`echo -e` is unnecessary and sometimes wrong.** `echo` unquoted does expand
  `\n`/`\t`, but `printf` is the safe default, especially with data.
- **Functions can't run in the background** with `&` — only external commands.
- **`read` returns status 1 at EOF** — that's normal; use it to drive loops
  (`while read -l line ... end < file`).
- **Don't append to universal vars in `config.fish`** — they'd grow every
  startup. Set them once at the shell.
- **`set -q` / `set -ql` only check *local* scope**, not globals/universals.
  Use `set -q --global VAR` to test a global. `$VAR` expansion *does* find
  globals; `set -ql` does not.
- **A top-level `set -l` is invisible to functions.** Use `set -g` if a function
  needs to read a top-level variable.
- **Reserved read-only variables** — never use `version` (or `status`, `_`,
  `PWD`, `SHLVL`) as a variable name. `$version` is the fish version string.
- **`set -q` queries existence**: `set -q VAR` / `set -q VAR[2]`; combine with
  `||` for defaults.

## Where to find more depth

- `references/syntax.md` — expansions, quotes, lists/slices, redirection, blocks,
  parameter expansion order, feature flags.
- `references/commands.md` — builtins cheat sheet: `set`, `test`, `string`,
  `math`, `printf`, `read`, `path`, `count`, `functions`, `status`, `exit`/`return`,
  `psub`, `argparse`.
- `references/string.md` — full `string` subcommand reference + a sed/grep/awk/cut
  → `string` cases table. Use `string` for all script text work, not sed/grep.
- `references/bash_migration.md` — full bash→fish mapping, idioms, gotchas.
- `examples/` — copy-paste script templates (CLI tool, batch file processor,
  config loader, functions library).
