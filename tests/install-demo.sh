#!/bin/sh -p
# Run directly on macOS. This launcher is the only entry point for the demo.
set -eu
umask 077

repo=$(CDPATH= cd -P -- "$(/usr/bin/dirname -- "$0")/.." && pwd -P)
fixture=$(/usr/bin/mktemp -d /private/tmp/starcrew-install-demo.XXXXXXXX)
case "$fixture" in
    /private/tmp/starcrew-install-demo.*) ;;
    *) printf '%s\n' 'Unexpected fixture path; stopping without cleanup.' >&2; exit 1 ;;
esac
fixture_id=$(/usr/bin/stat -f '%d:%i' "$fixture")
verified_fixture() {
    [ -d "$fixture" ] && [ ! -L "$fixture" ] && [ -O "$fixture" ] &&
        [ "$(CDPATH= cd -P -- "$fixture" && pwd -P)" = "$fixture" ] &&
        [ "$(/usr/bin/stat -f '%d:%i:%Lp' "$fixture")" = "$fixture_id:700" ]
}
cleanup() {
    if verified_fixture; then
        /bin/rm -rf -- "$fixture"
    else
        printf '%s\n' 'Fixture identity changed; stopping without cleanup.' >&2
        return 1
    fi
}
verified_fixture
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

/bin/mkdir "$fixture/bin" "$fixture/home" "$fixture/tmp"
for tool in node npm git timeout python3; do
    resolved=$(command -v "$tool") || resolved=
    case "$resolved" in
        /*) [ -f "$resolved" ] && [ -x "$resolved" ] &&
            /bin/ln -s "$resolved" "$fixture/bin/$tool" && continue ;;
    esac
    printf 'An absolute executable for %s is required.\n' "$tool" >&2
    exit 1
done

cd "$fixture"
/usr/bin/env -i HOME="$fixture/home" TMPDIR="$fixture/tmp" TMP="$fixture/tmp" TEMP="$fixture/tmp" \
    PATH="$fixture/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
    GIT_ALLOW_PROTOCOL=file GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 npm_config_offline=true \
    "$fixture/bin/timeout" --kill-after=5 100 /usr/bin/sandbox-exec -p "
(version 1)
(allow default)
(deny network*)
(deny file-write*)
(allow file-write* (subpath \"$fixture\") (subpath \"/dev\"))
" "$fixture/bin/python3" -I -B "$repo/tests/install-demo.py" --isolated-worker
