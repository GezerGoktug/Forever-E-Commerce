HEADER=$(head -n1 "$1" | tr -d '\r')
MAX=144

PATTERN='^(feat|fix|docs|ui|style|refactor|perf|test|chore|revert|ci|security)(\([a-z0-9._-]+\))?!?: .+'

if ! printf '%s' "$HEADER" | grep -Eq "$PATTERN"; then
  echo "❌ Commit message isn't conventional commit format."
  echo "   Example: feat(auth): add login"
  exit 1
fi

if [ ${#HEADER} -gt $MAX ]; then
  echo "❌ Commit message is very long: ${#HEADER} characters (most $MAX)"
  exit 1
fi
