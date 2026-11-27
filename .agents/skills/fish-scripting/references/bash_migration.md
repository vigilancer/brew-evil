# Bash → Fish Migration — Reference

How to think when converting. The number one cause of bad fish scripts is
drafting in bash and translating word-for-word. Instead, **rewrite in fish using
fish idioms** — see the idioms section. This file is the translation map plus
the deep gotchas.

## Syntax map (core)

| bash / sh                              | fish                                    |
|----------------------------------------|-----------------------------------------|
| `$VAR`, `${VAR}`, `${VAR:-default}`    | `$VAR`, `{$VAR}`, or `if not set -q VAR; set VAR default; end` |
| `${VAR:-x}` (default)                  | `if not set -q VAR; set VAR x; end`   |
| `${VAR:+y}`, `${VAR//a/b}`             | `if set -q VAR` guard / `string replace` |
| (multiline idiom works only split across lines; see deep gotcha 23) | — |
| `` `cmd` ``                            | `$(cmd)` or `(cmd)`                     |
| `$(cmd)`                               | `$(cmd)` or `(cmd)` (also works)        |
| `$(( a + b ))`, `$((i++))`             | `math $a + $b`; `set i (math $i + 1)`   |
| `$?`                                   | `$status`                               |
| `$@`, `$*`, `$1`…`$9`, `${@}`          | `$argv`, `$argv[1]`…                    |
| `$#`, `${#arr[@]}`                     | `count $argv`, `count $arr`             |
| `$!`                                   | `$last_pid`                             |
| `$0`                                   | `status filename` / `status basename`   |
| `$HOME`, `$PWD`                        | `$HOME`, `$PWD` (same)                  |
| `[[ $a == $b ]]`                       | `test "$a" = "$b"`                       |
| `[ -f x ]`, `[ -d x ]`                 | `test -f x`, `test -d x`                |
| `-eq -ne -lt -gt -le -ge`              | same (`test`) — ints **and** floats     |
| `&&`, `\|\|`                           | `and`, `or` (or keep `&&`/`\|\|`)       |
| `do` / `done`                          | `end`                                    |
| `then`                                 | (removed; `if cond ... end`)            |
| `fi`                                   | `end`                                    |
| `case x in a) ;; b) ;; esac`           | `switch x  case a ...; case b ...; end` |
| `until cond; do; done`                 | `while not cond; ...; end`              |
| `x(){ ... }` or `function x { ... }`   | `function x ... end`                    |
| `shift` / consume args                 | index `$argv[$i]` and advance; or `argparse` (see gotcha 20)
| `local x=1`                            | `set -l x 1`                            |
| `export X=1`                           | `set -gx X 1`                           |
| `unset X`                              | `set -e X`                              |
| `set -e` (exit on error)               | check `$status` / `or` / `if`           |
| `set -u` (nounset)                     | `set -q VAR` guards / `set -q VAR and ...` |
| `echo -e "a\tb\n"`                      | `printf '%s\t%s\n' a b`                 |
| `read -r line`                         | `read -l line`                          |
| `while read -r line; do ...; done`     | `while read -l line; ...; end < file`   |
| `arr=(a b c)`, `arr[0]`                | `set arr a b c`; `$arr[1]` (1-based)    |
| `arr+=(x)`                             | `set -a arr x`                          |
| `${arr[@]}`                            | `$arr` (already all elements)           |
| `${#lines[@]}`                         | `count $lines`                          |
| `{1..10}`                              | `( seq 1 10 )`                          |
| `$(ls)`                                | `( ls )` or `$( ls )`                   |
| `<<EOF … EOF` heredoc                  | `printf '%s\n' …` / multi-line `echo` / pipe |
| `foo <(bar)`                           | `( bar | psub )`                        |
| `foo > >(bar)`                         | avoid; use a pipe or temp file          |
| `( cmd )` subshell                     | not supported; use `set -l` scope or `fish -c 'cmd'` |
| `{ cmd1; cmd2; }` group                | `begin cmd1 cmd2 end`                   |
| `${x#/y}` / `${x%y}` / `${x/y/z}`      | `string split` / `string replace`       |
| `${x^}` / `${x,,}`                     | `string upper` / `string lower`         |
| `${x:pos:len}`                         | `string sub -o pos -l len`              |
| `(( a > b ))`                          | `test $a -gt $b` / `if test $a -gt $b`  |
| `type foo` / `which foo`               | `type -q foo`                           |
| `source script` / `. script`           | `source script`                         |
| `declare -a` / `export`                | `set -l` / `set -gx`                    |

## Idiomatic fish (write like this, not literal translations)

```fish
# bash:  if [ -f "$f" ]; then echo yes; fi
# fish:  if test -f "$f"
#           echo yes
#         end

# bash:  for f in *; do echo "$f"; done
# fish:  for f in *
#           echo $f
#         end

# bash:  count=$(wc -l < file)
# fish:  set count (grep -c '' file)   # or: string count (cat file)

# bash:  arr=(); for x in "${files[@]}"; do ...; done
# fish:  set files (ls); for x in $files ... end     # no empty array needed

# bash:  [ -z "${VAR:-}" ] && VAR=default
# fish:  if not set -q VAR
#           set VAR default
#         end

# bash:  result=$(grep foo file | head)
# fish:  set result (grep foo file | head)   # already captures all lines

# bash:  while IFS= read -r line; do echo "$line"; done < file
# fish:  while read -l line
#           echo $line
#         end < file
```

## Deep gotchas

1. **`test` quoting.** `test -n "$MANPATH"` — never `test -n $MANPATH`. Unquoted
   a multi-element var → "too many arguments" error; unset → tests the literal
   flag as non-empty. Same applies to `-z`, `-eq`, `=`, etc. Quote all variable
   operands in `test`.
2. **No `[[ ]]` and no `==`** in `test`. `test "$a" = "$b"`.
3. **No `set -e`.** There is no `errexit`. On error use:
   - `cmd || echo failed` / `cmd or die`
   - `cmd && next` (lazy)
   - `if test $status -ne 0; echo err; return 1; end`
   - `begin a b c end` runs `and`-chained; a failing command makes the block
     non-zero.
4. **Empty list vanishes in a token.** `set missing; echo {"$missing"}` →
   keeps empty string; `echo {$missing} word` → blank line (word disappears).
   Quote when you need the token preserved.
5. **Globs fail loudly.** `ls *.nonexistent` errors (failglob-like). But
   `set files *.nonexistent` is safe (nullglob-like); guard with
   `if count ( ls *.x ) >/dev/null` before using `ls` results.
6. **Variables don't glob.** `set pattern "*"; echo $pattern` prints literal
   `*`. Use `string match "$pattern" ...` to match.
7. **`&&`/`||` step by step, don't chain.** `a || b && c` does not behave like
   C. Long conditions → use `if`.
8. **`$status` resets every job.** Capture immediately: `cmd; set s $status`.
9. **`echo -e` is not needed and is unreliable.** Use `printf`.
10. **No subshells.** `( vars )` doesn't isolate like bash. Scope with
    `set -l`, or run explicit `fish -c '...'` for a fresh environment.
11. **Functions can't be backgrounded** with `&`; only external commands can.
12. **`read` status is 1 at EOF** (normal) — loop condition relies on it.
    When stdin is a redirected file or pipe in a non-interactive run, readline
    is not engaged, so no extra flag is needed (there is no `--no-readline`).
    To read a whole file into a list of lines, prefer
    `for line in (cat "$file")` — it captures stdout (no echo) and splits on
    newlines.
13. **`$?` does not exist.** Use `$status`.
14. **`$1` does not exist.** Use `$argv[1]`; `count $argv` for the count.
15. **`set foo=bar` is wrong.** `set foo bar`.
16. **No word splitting** means you don't quote variables for safety the way
    bash requires — but you DO quote them for `test` and when you want a single
    argument.
17. **Universal vars in config.fish grow unbounded** if appended every startup.
    Set them once at the shell, not in config.
18. **`case` has no fallthrough** and each case is a full block ending in `end`
    inside the `switch ... end`.
19. **`printf` with data containing `%`**: pass format separately —
    `printf '%s\n' $data`, never `printf $data`.
20. **`shift` is never necessary in fish** (fish has no `shift`). "Consuming"
    args by erasing them is pointless. Instead, keep an index and read the next
    positional directly: `set opt $argv[$i]; set i ( math $i + 1 )`, or let
    `argparse` strip recognized options for you. To drop the first arg, do
    `set argv $argv[2..-1]` only when you genuinely need a reshuffled list —
    usually indexing is clearer.
21. **`set -q VAR or set VAR default` is broken on ONE line** — the `or`
    branch silently never runs (verified on 4.9.3). Use the multi-line form or
    an `if not` guard:
    ```fish
    if not set -q VAR
        set VAR default
    end
    ```
    The C-style `set -q X and set VAR $X or set VAR default` is also unreliable
    (the middle term can skip the fallback). And note: `echo -s` in fish 4.x
    means "do not separate args with spaces", not "silent" — avoid it.

## Feature-flag-aware portability

If the script must run across fish versions, gate on `status test-feature`:
```fish
if status test-feature qmark-noglob
  # `?` is an ordinary character
else
  # `?` still globs a single char
end
```
Modern default (4.x) already assumes: `2>` not `^`, `?` non-globbing (unless
flag off), `string replace -r` needs fewer escapes, `&` inside a token doesn't
background, `test` requires an argument. Match the script's assumptions to the
target fish version.
