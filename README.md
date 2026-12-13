# What, Why and for Whom

A patched Homebrew, with a few features that upstream does not have. Mostly relevant to devices running macOS on Intel CPUs.

See the list of patches below to decide if it is of any use to you.

## how to start using brew-evil TODAY!

1. clone this repo

```sh
mkdir -p ~/brew-self
git clone https://github.com/vigilancer/brew-evil.git ~/brew-self
```

2. leave every patch file in place

   `0002`, `0004`, `0007`, `0009`, and `0010` each insert one line under the previous
   patch in `bin/brew`. Deleting `0001` makes `0002` fail to apply, so
   `./update-and-patch` stops. The same chain runs through `0004`, `0007`,
   `0009`, and `0010`. Turn a switch off with an empty value in step 4.

3. brew your own

   this will fetch the latest `brew` release with full history into `.bare`, apply patches on that history, and replace the `brew` submodule with the result. If `.bare` is already there and the fetch fails, it warns and continues with the tags it has.

   brew? brew! ah, brew...

```sh
./update-and-patch
```

4. point the installed Homebrew at this checkout

   `./enable` reads `HOMEBREW_BREW_GIT_REMOTE` from `~/.homebrew/brew.env` and
   points the install's `origin` at that URL. It does not change `brew.env`,
   does not apply patches, and does not update the installed Homebrew. After
   that, `brew update-reset` fetches from the patched repo. Set the variable
   yourself before running it.

```sh
./enable
```

   `./disable` comments that line out and resets the install onto the latest official tag already stored in `.bare`.

```sh
./disable
```

   The switches are already on. To turn one off, set it empty in `brew.env`:

```sh
EVILBREW_SHUT_UP_ABOUT_UNSUPPORTED_OS=        # patch 0001
EVILBREW_BUILD_FROM_SOURCES_YOU_PHILISTINE=   # patch 0002
EVILBREW_ODEPRECATED_AND_I_DONT_CARE=        # patch 0004
EVILBREW_INFO_VERBOSE=                        # patch 0007
EVILBREW_FETCH_PRINT_COMMAND=                 # patch 0009
EVILBREW_SHUT_UP_ABOUT_TIER_3=                # patch 0010
```

   `EVILBREW_FORMULA_OVERLAY` only overrides the overlay directory. The overlay is already on.  
   `0005` and `0006` have no switch. They apply as long as the patch is installed.

5. pick up a newer patched tag

   `./update-and-patch` only moves the checkout in this repo.
   `brew update-reset` fetches that checkout into the installed Homebrew and checks out the moved tag.
   Use it instead of `brew update`. Each run rewrites history, and `brew update` tries to rebase.

```sh
./update-and-patch && brew update-reset
```

6. check that everything goes as expected

```sh
brew config
```

   `ORIGIN` should match `HOMEBREW_BREW_GIT_REMOTE`.

## short overview of patches

`0001-unsupported-os-silent.patch`  
The warning that Intel macOS is not supported stays off.  
`EVILBREW_SHUT_UP_ABOUT_UNSUPPORTED_OS` is set for you.  
To bring the warning back, set `EVILBREW_SHUT_UP_ABOUT_UNSUPPORTED_OS=` in `brew.env`.

Take that Apple Silicon!

`0002-build-from-source.patch`  
Builds _everything_ from source, including dependencies, even when bottles are available.  
`EVILBREW_BUILD_FROM_SOURCES_YOU_PHILISTINE` is set for you.  
Set `EVILBREW_BUILD_FROM_SOURCES_YOU_PHILISTINE=` in `brew.env` to use bottles again.

`0003-formula-overlay.patch`  
Now it is possible to create a local overlay for any formula.  
No need to mess with taps.  
No need to wait for upstream fixes.  
Just create a formula with the same name locally and brew will treat it like a regular formula.  
The directory is `~/.homebrew/formula-overlays` unless `$EVILBREW_FORMULA_OVERLAY` points somewhere else.  
A missing directory is ignored.  
`brew fetch` and `brew install` may reload that file by path; the overlay directory is allowed, and the formula stays in `homebrew/core`.

`0004-odeprecated-silent.patch`  
Homebrew does not warn about environment variables marked `odeprecated: true`.  
Variables marked `odisabled: true` still warn.  
`EVILBREW_ODEPRECATED_AND_I_DONT_CARE` is set for you.  
Set `EVILBREW_ODEPRECATED_AND_I_DONT_CARE=` in `brew.env` to show those warnings again.

`0005-info-installed-dependents.patch`  
No switch.  
`brew info` lists installed formulae that depend on this one, grouped by how they depend on it:  
Required, Recommended, Optional, Build, Test, Implicit.  
Empty groups are skipped. Casks are not included.  
Only shown in a terminal, same as the old one-line dependent count.

`0006-info-recursive-runtime-names.patch`  
No switch.  
`brew info` prints the names in `Recursive Runtime`, not only a count.  
Each name is marked installed or missing.  
The list is the runtime tree recorded when the formula was installed.

`0007-info-verbose.patch`  
`brew info` shows the same output as `brew info --verbose`.  
`EVILBREW_INFO_VERBOSE` is set for you.  
Set `EVILBREW_INFO_VERBOSE=` in `brew.env` to turn that off.

`0009-manual-fetch-command.patch`  
Every download prints a command that fetches that file or git repo into Homebrew's cache.  
`brew fetch --print-command` does the same.  
`EVILBREW_FETCH_PRINT_COMMAND` is set for you.  
Set `EVILBREW_FETCH_PRINT_COMMAND=` in `brew.env` to stop printing the command.  
Copy the command and run it when a download stalls. The next `brew fetch` then sees the file as already downloaded.

`0010-tier-3-silent.patch`  
A source build does not say that non-default options are expected Tier 3 behaviour.  
The closing notice, "This is a Tier 3 configuration", stays off too.  
A disabled, deprecated, or `--HEAD` formula still reports its own reason.  
`EVILBREW_SHUT_UP_ABOUT_TIER_3` is set for you.  
Set `EVILBREW_SHUT_UP_ABOUT_TIER_3=` in `brew.env` to show those messages again.

## caveats

`0008-clear-receipt-cache.patch` was removed on 7.0.7. Upstream already runs `Tab.clear_cache` right after `build`.

As you can see, there is no way yet to tie patches to a specific `brew` version.  
Upstream changes can break the patches.  
If that happens, ask your favorite agent to fix them.  
Or wait for me to push an update to this repo.

