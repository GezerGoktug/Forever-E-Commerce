CLI_GITLEAKS=$GITLEAKS
CLI_SEMGREP=$SEMGREP
[ -f .hooks.env ] && . ./.hooks.env
GITLEAKS=${CLI_GITLEAKS:-${GITLEAKS:-on}}
SEMGREP=${CLI_SEMGREP:-${SEMGREP:-on}}

[ "$GITLEAKS" = "off" ] && [ "$SEMGREP" = "off" ] && exit 0

if ! docker info >/dev/null 2>&1; then
  echo "⚠️  Docker is not running: gitleaks/semgrep skipped."
  exit 0
fi

COMPOSE="docker compose --profile tools"

# Start the tool container once; afterwards it keeps running.
ensure_running() {
  if [ -z "$($COMPOSE ps --status running -q "$1" 2>/dev/null)" ]; then
    echo "🐳 Starting $1 container (first run downloads the image)..."
    $COMPOSE up -d "$1" || return 1
  fi
}

# Gitleaks: secrets in staged changes
if [ "$GITLEAKS" != "off" ]; then
  ensure_running gitleaks || { echo "❌ Couldn't start gitleaks container."; exit 1; }
  echo "🔍 gitleaks..."
  if ! $COMPOSE exec -T gitleaks gitleaks git --staged --config .gitleaks.toml --redact --verbose --no-banner .; then
    echo "❌ gitleaks found secrets in staged changes."
    exit 1
  fi
fi

# Semgrep: staged files only. Rules (fetched by semgrep itself):
#   - maintained registry rulesets: p/default + p/nodejsscan (Node) + p/expressjs (Express)
#   - .semgrep.yml: general rules none of those cover
# INFO findings are not shown (e.g. helmet "header is set" notices).
# Excluded registry rules (too noisy, replaced in .semgrep.yml):
#   node_insecure_random_generator: flags every Math.random() -> insecure-random-for-secret
STAGED=$(git diff --cached --name-only --diff-filter=ACMR)
if [ "$SEMGREP" != "off" ] && [ -n "$STAGED" ]; then
  ensure_running semgrep || { echo "❌ Couldn't start semgrep container."; exit 1; }
  echo "🔍 semgrep..."

  # One file per line -> arguments (keeps file names with spaces intact).
  set -f
  IFS='
'
  set -- $STAGED
  unset IFS
  set +f

  $COMPOSE exec -T semgrep semgrep scan \
    --config p/default --config p/nodejsscan --config p/expressjs --config .semgrep.yml \
    --exclude-rule ajinabraham.njsscan.crypto.crypto_node.node_insecure_random_generator \
    --severity WARNING --severity ERROR \
    --error --metrics off --quiet "$@"
  case $? in
    0) ;;
    1) echo "❌ semgrep found issues in staged files."; exit 1 ;;
    *) echo "⚠️  semgrep couldn't run (no internet?): skipped." ;;
  esac
fi
