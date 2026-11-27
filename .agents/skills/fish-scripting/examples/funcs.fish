#!/usr/bin/env fish
# funcs.fish — a small library of reusable fish functions. Source this from a
# script or config: `source funcs.fish`. Each function is self-contained and
# uses local scope so it never leaks variables into the caller.

function say
    # say [--color NAME] MESSAGE...
    # Option specs are single-quoted: `c/color=` means short -c, long --color,
    # trailing `=` = the option requires a value. `or return` MUST be on its
    # own line after `--`, otherwise fish treats it as another argument.
    argparse 'c/color=' -- $argv
    or return
    # $argv still holds the message words (argparse removed the --color option).
    # Default color is empty (no color). `set_color default` is NOT valid in
    # fish — the only way to emit "no color" is to skip set_color entirely.
    set --local color
    if set -ql _flag_color
        set color $_flag_color[1]
    end
    # Print message and reset as separate statements so spaces between
    # message words are preserved. NOTE: `echo -s` in fish 4.x does NOT mean
    # "silent" — it means "do not separate arguments with spaces", so it
    # would mangle multi-word messages and would also emit a stray newline
    # when the color is empty. Do not use it for colored output.
    if test -z "$color"
        echo $argv
    else
        set_color $color
        echo $argv
        set_color --reset
    end
end

function clamp
    # clamp MIN MAX VALUE  -> prints VALUE clamped to [MIN, MAX]
    if test ( count $argv ) -ne 3
        echo "clamp requires MIN MAX VALUE" >&2
        return 1
    end
    set --local min $argv[1]
    set --local max $argv[2]
    set --local value $argv[3]
    # NOTE: `set a $argv[1] b $argv[2]` does NOT set two variables — fish
    # assigns the whole list to `a`. Use one `set` per variable.
    # Quote operands: `test` reads an unquoted value like `-3` as an option.
    if test "$value" -lt "$min"
        echo "$min"
    else if test "$value" -gt "$max"
        echo "$max"
    else
        echo $value
    end
end

function repeat_fn
    # repeat_fn N BODY  -> calls the function BODY N times, passing the index
    if test ( count $argv ) -ne 2
        echo "repeat_fn requires N and a function name" >&2
        return 1
    end
    set --local n $argv[1]
    set --local fn $argv[2]
    if not test $n -ge 1
        echo "count must be >= 1" >&2
        return 1
    end
    for i in ( seq $n )
        $fn $i
    end
end

function ensure_dir
    # ensure_dir DIR...  -> mkdir -p each, reporting only failures
    if test ( count $argv ) -eq 0
        echo "ensure_dir requires at least one directory" >&2
        return 1
    end
    set --local d
    for d in $argv
        if mkdir -p $d
            echo "ready: $d"
        else
            echo "could not create: $d" >&2
        end
    end
end

function with_log
    # with_log FILE COMMAND ARGS...  -> run COMMAND, tee stdout to FILE
    if test ( count $argv ) -lt 2
        echo "with_log requires FILE and a COMMAND" >&2
        return 1
    end
    set --local log $argv[1]
    # Reassign $argv instead of `shift` (fish has no shift): keep everything
    # from the second argument onward as the command.
    set --local cmd $argv[2..-1]
    $cmd | tee $log
end
