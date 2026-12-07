fail() {
  echo "❌ $1/node_modules is $2."
  echo "   Run: cd $1 && $3"
  exit 1
}

DIR=frontend
LOCK="$DIR/pnpm-lock.yaml"
INSTALLED="$DIR/node_modules/.pnpm/lock.yaml"

if [ -f "$LOCK" ]; then
  [ -f "$INSTALLED" ] || fail "$DIR" "missing" "pnpm i"
  cmp -s "$LOCK" "$INSTALLED" || fail "$DIR" "out of date with pnpm-lock.yaml" "pnpm i"
fi

DIR=backend
LOCK="$DIR/package-lock.json"
INSTALLED="$DIR/node_modules/.package-lock.json"

if [ -f "$LOCK" ]; then
  [ -f "$INSTALLED" ] || fail "$DIR" "missing" "npm i"
  node -e '
    const fs = require("fs");
    const read = (f) => JSON.parse(fs.readFileSync(f, "utf8")).packages || {};
    const lock = read(process.argv[1]);
    const installed = read(process.argv[2]);
    delete lock[""];
    const stale =
      Object.entries(lock).some(([k, p]) =>
        installed[k] ? installed[k].version !== p.version : !p.optional) ||
      Object.keys(installed).some((k) => !lock[k]);
    process.exit(stale ? 1 : 0);
  ' "$LOCK" "$INSTALLED" || fail "$DIR" "out of date with package-lock.json" "npm i"
fi
