#!/usr/bin/env fish
# cli_tool.fish — idiomatic CLI tool skeleton using argparse.
# Run: fish cli_tool.fish [--help] [--count N] NAME [NAME ...]

function usage
    echo "usage: $(status basename) [OPTIONS] NAME [NAME ...]"
    echo
    echo "Options:"
    echo "  -h, --help          Show this help"
    echo "  -c, --count N       Only greet the first N names"
end

function cli_tool
    # Parse options. The `--` separates the option specs from the args to parse.
    # `or return` MUST be on the next line: anything after `--` is the argument
    # list, so `or return` on the same line would be parsed as literal args.
    argparse h/help c/count= -- $argv
    or return

    if set -ql _flag_help
        usage
        return 0
    end

    # $argv now holds only the positional arguments (optionals were consumed).
    if test ( count $argv ) -eq 0
        usage
        return 1
    end

    # Default: greet everyone. Only cap when -c/--count was supplied.
    # Default: greet everyone; cap only when -c/--count was supplied.
    set max ( count $argv )
    if set -ql _flag_count
        # Validate non-negative integer first; avoids letting `math` leak its
        # error message for bad input. `-q` required: `string match` prints its
        # matched input by default.
        if not string match -q -r '^[0-9]+$' -- "$_flag_count"
            echo "invalid --count value: $_flag_count" >&2
            return 1
        end
        set max ( math "$_flag_count" )
    end

    set greeted 0
    for name in $argv
        if test $greeted -ge $max
            break
        end
        echo "Hello, $name!"
        set greeted ( math $greeted + 1 )
    end
end

cli_tool $argv
