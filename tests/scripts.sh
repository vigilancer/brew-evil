#!/bin/sh
# Missing .bare must not rewrite brew.env.
# A second ./update-and-patch must pick up an edited patch file.
set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

home=$tmp/home
mkdir -p "$home/.homebrew" "$tmp/bin"
printf '%s\n' 'HOMEBREW_BREW_GIT_REMOTE=git@github.com:example/evil-brew.git' >"$home/.homebrew/brew.env"
before=$(cat "$home/.homebrew/brew.env")
cat >"$tmp/bin/brew" <<'EOF'
#!/bin/sh
echo brew-called >&2
exit 1
EOF
chmod +x "$tmp/bin/brew"
cp "$root/disable" "$tmp/disable"
chmod +x "$tmp/disable"

set +e
XDG_CONFIG_HOME= HOMEBREW_XDG_CONFIG_HOME= HOME="$home" PATH="$tmp/bin:$PATH" \
  "$tmp/disable" >"$tmp/disable.out" 2>"$tmp/disable.err"
status=$?
set -e
if [ "$status" -eq 0 ]; then
  echo "disable should fail when .bare is missing" >&2
  exit 1
fi
if [ "$(cat "$home/.homebrew/brew.env")" != "$before" ]; then
  echo "disable changed brew.env before the install switched" >&2
  exit 1
fi
if grep -q brew-called "$tmp/disable.err"; then
  echo "disable called brew before noticing .bare is missing" >&2
  exit 1
fi

src=$tmp/src
manage=$tmp/manage
mkdir -p "$src" "$manage/patches"
printf 'a\n' >"$src/hello.txt"
git -C "$src" init -q -b main
git -C "$src" add hello.txt
git -C "$src" -c user.name=test -c user.email=test@example.com commit -q -m init
git -C "$src" tag 1.0.0
git init -q -b main "$manage/brew"

cat >"$manage/patches/0001-hello.patch" <<'EOF'
diff --git a/hello.txt b/hello.txt
--- a/hello.txt
+++ b/hello.txt
@@ -1 +1 @@
-a
+b
EOF

awk -v url="$src" '
  $0 == "upstream=https://github.com/Homebrew/brew" { print "upstream=" url; next }
  { print }
' "$root/update-and-patch" >"$manage/update-and-patch"
chmod +x "$manage/update-and-patch"
grep -F -q "upstream=$src" "$manage/update-and-patch"

if ! "$manage/update-and-patch" >"$tmp/run1.out" 2>"$tmp/run1.err"; then
  echo "first update-and-patch failed" >&2
  cat "$tmp/run1.out" "$tmp/run1.err" >&2
  exit 1
fi
if [ "$(cat "$manage/brew/hello.txt")" != "b" ]; then
  echo "first run did not apply the patch" >&2
  exit 1
fi

cat >"$manage/patches/0001-hello.patch" <<'EOF'
diff --git a/hello.txt b/hello.txt
--- a/hello.txt
+++ b/hello.txt
@@ -1 +1 @@
-a
+c
EOF

if ! "$manage/update-and-patch" >"$tmp/run2.out" 2>"$tmp/run2.err"; then
  echo "second update-and-patch failed" >&2
  cat "$tmp/run2.out" "$tmp/run2.err" >&2
  exit 1
fi
if [ "$(cat "$manage/brew/hello.txt")" != "c" ]; then
  echo "edited patch was not applied" >&2
  cat "$tmp/run2.out" >&2
  exit 1
fi

echo ok
