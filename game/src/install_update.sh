#!/bin/sh
# Supplied by the installed app. Values are positional arguments, never shell code.
set -eu
parent=$1 target=$2 package=$3 digest=$4
dir=$(dirname "$target")
cd "$dir"
work=$(mktemp -d "$dir/.raceitup-update.XXXXXXXX")
note="$(dirname "$package")/result.txt"
old="$work/previous"
trap 'if [ -e "$old" ]; then
    if [ -e "$target" ]; then mv "$target" "$work/failed" || exit 1; fi
    mv "$old" "$target" || exit 1
fi
rm -rf "$work"
rm -f "$package"' EXIT
case "$(uname -s)" in
    Darwin)
        actual=$(/usr/bin/shasum -a 256 < "$package")
        [ "${actual%% *}" = "$digest" ]
        /usr/bin/ditto -x -k "$package" "$work"
        new="$work/RaceItUp/RaceItUp.app"
        /usr/bin/codesign --verify --deep --strict "$new"
        [ -x "$new/Contents/MacOS/RaceItUp" ]
        ;;
    Linux)
        actual=$(sha256sum < "$package")
        [ "${actual%% *}" = "$digest" ]
        tar -xzf "$package" -C "$work" RaceItUp
        new="$work/RaceItUp/RaceItUp.x86_64"
        [ -f "$new" ] && [ ! -L "$new" ]
        chmod 755 "$new"
        ;;
    *) exit 1 ;;
esac
# Signal readiness only after unpacking and validating the candidate.
printf ready > "$work/ready"
mv "$work/ready" "$note"
i=0
while kill -0 "$parent" 2>/dev/null; do
    i=$((i+1))
    [ "$i" -lt 600 ] || exit 1
    sleep 0.1
done
launch() {
    if [ "$(uname -s)" = Darwin ]; then
        /usr/bin/open -n "$target"
    else
        "$target" </dev/null >/dev/null 2>&1 &
    fi
}
printf failed > "$note"
if [ "$(uname -s)" = Linux ]; then
    for library in "$work"/RaceItUp/lib*.so*; do
        [ -f "$library" ] && [ ! -L "$library" ]
        install -m 755 "$library" "$dir/$(basename "$library").next"
        mv "$dir/$(basename "$library").next" "$dir/$(basename "$library")"
    done
fi
mv "$target" "$old"
if mv "$new" "$target" && launch; then
    rm -rf "$old"
    rm -f "$note"
else
    if [ -e "$target" ]; then mv "$target" "$work/failed"; fi
    mv "$old" "$target"
    launch
    exit 1
fi
