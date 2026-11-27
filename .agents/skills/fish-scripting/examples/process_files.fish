#!/usr/bin/env fish
# process_files.fish — batch processor: copy a set of files to a destination,
# with existence checks, dry-run, and safe globbing.
# Run: fish process_files.fish [--dry-run] [--dest DIR] PATTERN [PATTERN ...]
#
# Option handling by indexing $argv directly (no `shift` — fish has none,
# and it's unnecessary anyway: just read the next positional by index).

set color_error ( set_color red )
set color_ok ( set_color green )
set color_reset ( set_color --reset )

function die
    # Print an error to stderr. Callers must follow with an explicit
    # `return 1` (a function's `return` does not stop the caller).
    echo -s $color_error "error: $argv" $color_reset >&2
end

function process_files
    set --local i 1
    set --local dest .
    set --local dry_run false

    # First pass: consume leading options by index. A leading `-` that is
    # not `--` is treated as a pattern (filenames may legitimately start
    # with `-`); `--` stops option parsing.
    while test $i -le ( count $argv )
        set opt $argv[$i]
        # `--` or `-` alone: stop option parsing. (`test $opt = -- -` does
        # NOT work — the trailing `-` is misparsed as a `test` operator.)
        if test $opt = --
            set i ( math $i + 1 )
            break
        end
        if test $opt = -
            set i ( math $i + 1 )
            break
        end
        # Match options by exact name, and detect unknown ones with a
        # string test (NOT a case glob: fish globs case patterns against the
        # filesystem, so a pattern like '*-...' errors when nothing matches).
        if test $opt = --dry-run
            set dry_run true
            set i ( math $i + 1 )
        else if test $opt = --dest
            if test ( math $i + 1 ) -gt ( count $argv )
                die "--dest requires a directory argument"
                return 1
            end
            set dest $argv[ ( math $i + 1 ) ]
            set i ( math $i + 2 )
        else if string match -q -r '^-' -- "$opt"
            die "unknown option: $opt"
            return 1
        else
            break # first positional: options are done
        end
    end

    # Remaining items ($argv[i..-1]) are the file patterns.
    set --local patterns $argv[$i..-1]

    if test ( count $patterns ) -eq 0
        die "no file patterns given"
        return 1
    end

    # Collect existing regular files. A `for` glob that matches nothing
    # expands to zero arguments (nullglob-like), so unmatched patterns
    # simply contribute nothing instead of erroring.
    set files
    for pattern in $patterns
        for f in $pattern
            if test -f $f
                set files $files $f
            end
        end
    end

    if test ( count $files ) -eq 0
        die "no files matched the given patterns"
        return 1
    end

    if test $dry_run = false
        if not test -d $dest
            die "destination directory does not exist: $dest"
            return 1
        end
    end

    for f in $files
        set base ( basename $f )
        if test $dry_run = true
            echo "dry-run would process: $f -> $dest/$base"
        else
            if cp $f $dest/$base
                echo -s $color_ok "processed: $base" $color_reset
            else
                echo -s $color_error "failed: $f" $color_reset >&2
            end
        end
    end
end

process_files $argv
