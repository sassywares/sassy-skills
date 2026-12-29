# Loaded only for Node runtime modes. No legacy fallback on a broken install.
mode_validate_config() {
  local entry="$SCRIPT_DIR/runtime/cli.mjs" version
  if ! command -v node >/dev/null || ! version="$(node --version 2>/dev/null)" ||
     [[ ! "$version" =~ ^v([0-9]+)\. ]] || (( BASH_REMATCH[1] < 18 )); then
    echo 'detect.sh: --validate-config requires Node.js 18 or newer on PATH' >&2
    exit 2
  fi
  [[ -f "$entry" && -r "$entry" && -s "$entry" ]] || {
    echo "detect.sh: missing runtime $entry — reinstall sassy-setup" >&2
    exit 2
  }
  # Import rather than execute: a truncated but valid module must not exit 0.
  exec node --input-type=module -e '
    import { pathToFileURL } from "node:url";
    try {
      const { main } = await import(pathToFileURL(process.argv[1]));
      const status = main(process.argv.slice(2));
      if (![0, 1, 2].includes(status)) throw new Error("invalid runtime result");
      process.exitCode = status;
    } catch (error) {
      console.error(`detect.sh: incomplete runtime — reinstall sassy-setup: ${error.message}`);
      process.exitCode = 2;
    }
  ' -- "$entry" validate "$1/.sassywares/config.yaml" "$2"
}
