# Fish Builtins — Reference (authoritative, fish 4.9.3)

Cheat sheet for the builtins you'll reach for when writing scripts. Canonical
source: `/usr/local/Cellar/fish/4.9.3/share/doc/fish/cmds/<name>.html`.

## set — variables
- `set NAME VALUE...` assign (VALUE is a list). `set -a/-p NAME VALUE`
  append/prepend. `set -e NAME` erase. `set -q NAME` query existence.
- Scopes: `-l/--local` (block), `-f/--function`, `-g/--global`, `-U/--universal`.
- Export: `-x/--export`, `-u/--unexport`. These are states, not scopes.
- `set -q VAR[2]` queries a specific element. No `unset`/`export`/`declare` —
  all handled by `set`.
- Gotcha: `set foo=bar` is WRONG (sets `foo` to `=` and `bar`). Use `set foo bar`.

## test / [ — conditions
POSIX subset. Returns status 0/1. **No `[[ ]]`, no `==`** (use `=`).
- Files/dirs: `-b -c -d -e -f -g -L -O -p -r -s -S -u -w -x`, `-nt` (newer),
  `-ot` (older), `-ef` (same file), `-t FD` (is a TTY).
- Strings: `S1 = S2`, `S1 != S2`, `-n STRING` (non-empty), `-z STRING` (empty).
- Numbers: `-eq -ne -gt -ge -lt -le` (integers **and** floats).
- Combine: `-a` (and), `-o` (or), `! EXPR`, `( EXPR )` grouping.
- **Always quote variables**: `test -n "$MANPATH"`. Unquoted `test -n $VAR` with
  a multi-element var → too many arguments error; with unset var → tests the
  literal flag.
- Prefer `path`, `string`, `type`, `contains` for many checks (see below).

## string — text manipulation (replaces `${x%y}`, `${x#y}`, `${x/y/z}`, grep/sed)
- **Use `string` for all script text work; not sed/grep/awk/tr/cut.** Full ref +
  cases table: `references/string.md`.
- Operates on each input STRING independently → one output line per input; `-q`
  sets `$status` (grep-style test); always `--` before a value that may start with `-`.
- `string length`, `string lower`, `string upper`, `string repeat [-n COUNT]`
- `string trim [-l|-r] [-c CHARS]`; `string pad -w N [-c CH] [-r|-C]` (default: pad on LEFT; `-r`=pad after, `-C`=center)
- `string replace LITERAL REPL`; `string replace -r REGEX REPL` (regex); `-a` all matches
- `string match 'pat'` (glob, `-q` status), `-r` regex, `-a` all, `-n` = start+length
- `string split SEP -f N` (fields 1-based); `string join SEP` (1st positional = sep); `string join0` (NUL)
- `string sub -s START -l LENGTH` (1-based; `-e END`, negative = from end); `string shorten -w MAX` (ellipsis)
- `string collect` (multiline command-substitution → ONE arg), `string escape`/`unescape`
- Match examples: `string match -q -- 'prefix*' $x` (quote `--` to stop option
  parsing; patterns starting with `-`).

## math — arithmetic
- `math EXPR...` — space-separated operators/operands or a quoted expression.
- Floats: `math 5 / 2` → `2.5`. `--scale=0` for integer output.
- `*` must be quoted/escaped (glob); `x` is an alternate multiply operator.
- Parentheses must be quoted: `math '(5 + 2) * 4'`.
- Functions: `abs sqrt ln log sin cos tan ...`. Constants via `pi`.

## printf / echo — output
- Prefer `printf '%s\n' $item` (predictable, no data interpreted).
- `echo` expands `\n \t ...` when **unquoted**: `echo a\tb` prints a tab. Avoid
  `echo -e` (unnecessary; can misbehave).
- `printf` format specifiers: `%s %d %f %x %b` etc.
- **`echo -s` does NOT mean "silent" in fish 4.x** — it means "do not
  separate arguments with spaces", so `echo -s hello world` → `helloworld`.
  Use it intentionally (e.g. to glue escape codes to text); for multi-word
  colored output, use `set_color red; echo "the message"; set_color --reset`.

## read — input
- `-l/--local` reads one line, splits on spaces/tabs into vars. `-L/--line`
  reads a whole line into one var (default is `-l`, space-splitting).
  There is **no default `$REPLY`** — read's output goes to stdout, so capture
  it (`set line (read -l < file)`) or drive a loop.
- Flags: `-n N`/`--nchars`, `-d DELIM` (delimiter), `--prompt-str=`.
  Splits into multiple vars: `read -l first rest` (rest gets the remainder).
- Returns status **1 at EOF** — use it to drive `while read -l line ... end`.
- **No `--no-readline`** (it is not an option). When stdin is a redirected file
  or pipe in a non-interactive run, readline is not engaged, so nothing extra
  is needed. To read a whole file into a list of lines, use
  `for line in (cat "$file")` — command substitution captures stdout (no
  echo) and splits on newlines.
- Gotcha: a bare `while read line ... end < file` **echoes each line to
  stdout**; use `-l`/`-L` with a captured variable, or `for line in (cat ...)`,
  to avoid the noise.

## path — path checks/operations
- `path is -rf -- DIR`, `path is file/dir/link/symlink -- P`, `path expand`.
- `path split`, `path dirname`, `path basename`, `path tail`, `path common`.
- Great for conditional file checks: `if path is -f -- $file`.

## count / contains — list inspection
- `count $list` → number of elements (replaces `$#`).
- `contains needle $list` → status 0 if present, nothing printed.
  `contains -i -- needle $list` (case-insensitive; `--` for leading `-`).
- Lists pass element-by-element to commands: `set args -r "s" ; grep $args .`

## status — runtime info
- `$status` last job status; `$pipestatus` list for pipes.
- `status is-interactive`, `status is-login`, `status is-command-substitution`
- `status current-command`, `status current-commandline`, `status filename`
- `status basename`, `status dirname`, `status line-number`, `status fish-path`
- `status function`, `status current-function`, `status stack-trace`
- `status features`, `status test-feature FLAG`, `status control`

## functions — manage functions
- `function NAME --description "..." ... end` to define.
- `functions -q NAME` (exist?), `functions NAME` (print definition),
  `functions -n` (names), `functions -a` (all).
- `functions -e NAME` erase; `functions -c OLD NEW` copy; `functions -d DESC F`
  set description.
- `funcsave NAME` / `funced NAME` to persist/edit autoloaded functions.

## exit / return — control
- `exit [N]` — exit the script (default 0).
- `return [N]` — return from a function; sets `$status`.
- `return` with no value returns the current `$status`.

## psub — process substitution
- `cmd | psub` → prints a temp filename with `cmd`'s output. Equivalent to bash
  `<(cmd)`. `diff <(a) <(b)` → `diff (a | psub) (b | psub)`.
- No equivalent to bash `>(cmd)`. Often avoidable with a pipe or a temp file.

## argparse — option parsing (prefer over manual)
```fish
function tool
  argparse h/help c/count= -- $argv
  or return                                      # `=` = takes an argument; `or return` on its OWN line
  if set -ql _flag_help
    echo "tool [-h|--help] [-c|--count N] [ARGS...]"
    return 0
  end
  set --erase argv                               # positionals remain
  # _flag_count holds the option argument if given
  ...
end
```
- Recognized options are removed from `$argv`. `--` is mandatory and separates
  options from the arg list. Failure (unknown option) prints an error and
  returns non-zero — `or return` exits.
- Flags become `_flag_<name>`; option-arguments become `_arg_<name>`.
- **Option spec matters: `x/name` (boolean) vs `x/name=` (takes a value).**
  Without the trailing `=`, argparse treats the option as a boolean switch:
  `greet --name Dave` consumes `--name` but leaves `Dave` as a positional, and
  `_flag_name` is only set if `--name` was literally passed. A value-taking
  option needs `=`: `argparse n/name= -- $argv` sets `_flag_name=Dave`. Match
  the spec to whether the usage shows `-n NAME` or just `-n`.

## misc useful builtins
- `command NAME args` — bypass function/alias, call the real command/builtin.
- `builtin NAME args` — call a builtin directly.
- `type -q NAME` — true if command/function/builtin exists.
- `source FILE` — run a script in the current shell (vars persist). Reads stdin:
  `somecommand | source`.
- `eval STR` — parse and run a string as fish.
- `isatty STDIN|STDOUT|STDERR`.
- `random` — random number / random element of a list.
