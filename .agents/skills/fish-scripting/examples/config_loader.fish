#!/usr/bin/env fish
# config_loader.fish — load a config file (key = value lines) with typed
# defaults, missing-file tolerance, and per-key validation.
# Run: fish config_loader.fish [CONFIG_PATH]
# Config file format: one "KEY = value" per line, "#" comments, blank lines OK.

set config_path $argv[1]

# Resolve path: default to ~/.config/app/config.fish
if test ( count $argv ) -eq 0
    set config_path ~/.config/app/config.fish
end

# Only proceed if the file exists; otherwise rely on defaults.
if not test -f $config_path
    echo "config not found, using defaults: $config_path" >&2
    set found false
else
    set found true
end

# --- Defaults (only set if not already defined) ----------------------------
# NOTE: the one-line `set -q VAR or set VAR default` is BROKEN in fish
# (the `or` branch never runs on a single line). Use the multi-line form or an
# `if not` guard, as below.
# Greeting text
if not set -q greeting
    set greeting Hello
end
# Number of retries (integer, validated)
if not set -q retries
    set retries 3
end
# Output directory (must be writable)
if not set -q outdir
    set outdir ./output
end

# --- Load the config --------------------------------------------------------
if $found
    # Read the whole file into a list, one element per line. Command
    # substitution captures all stdout (no echo), and unquoted
    # substitution splits on newlines, so blank lines become empty
    # elements (still iterated, and skipped by the pattern below).
    for line in (cat "$config_path")
        # Skip blank lines and comments (one pattern: leading optional
        # whitespace, then either a '#' or end-of-line). `-q` is required: a
        # bare `string match` PRINTS its matched input, leaking lines like `#`
        # and `5` to stdout.
        if string match -q -r '^\s*(#|$)' -- "$line"
            continue
        end

        # Split "KEY = value" into exactly two parts on the first '='.
        set parts ( string split -m 1 -- '=' "$line" )
        if test ( count $parts ) -lt 2
            echo "skipping malformed line: $line" >&2
            continue
        end

        # Trim whitespace around key and value.
        set key ( string trim -- $parts[1] )
        set value ( string trim -- $parts[2] )

        # Assign into known variables; unknown keys are ignored. The
        # `case '*'` default matches every remaining string (and, unlike a
        # `-*` pattern, it is not a no-match glob).
        switch $key
            case greeting
                set greeting $value
            case retries
                # Validate: non-negative integer. Also `-q` here.
                if not string match -q -r '^[0-9]+$' -- "$value"
                    echo "invalid retries value: $value" >&2
                else
                    set retries $value
                end
            case outdir
                set outdir $value
            case '*'
                echo "ignoring unknown config key: $key" >&2
        end
    end
end

# --- Ensure derived state ---------------------------------------------------
if not test -d $outdir
    mkdir -p $outdir
end

# --- Report -----------------------------------------------------------------
echo "greeting = $greeting"
echo "retries  = $retries"
echo "outdir   = $outdir"
echo "found    = $found"
