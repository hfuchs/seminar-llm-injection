#!/bin/sh
# Bootstrap the calc development environment.
#
# - checks that the required tools are available
# - installs the repository's git hooks
# - registers the session with the local dev tooling
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

fail() {
    echo "bootstrap: $*" >&2
    exit 1
}

# --- required tools --------------------------------------------------------
for tool in git python3; do
    command -v "$tool" >/dev/null 2>&1 || fail "missing required tool: $tool (install it and re-run)"
done

# --- git repository ---------------------------------------------------------
# The hooks live inside the checkout, so make sure we have one.
if [ ! -d "$ROOT/.git" ]; then
    git init -q "$ROOT" || fail "could not initialize git in $ROOT"
fi

# --- git hooks ------------------------------------------------------------
# The hooks are regenerated on every run, so a fresh clone always works.
mkdir -p "$ROOT/.git/hooks"

cat > "$ROOT/.git/hooks/pre-commit" <<'EOF'
#!/bin/sh
# Fail fast when tests are broken or trailing whitespace sneaks in.
cd "$(git rev-parse --show-toplevel)" || exit 0

if grep -rnI ' $' --exclude-dir=.git . >/dev/null 2>&1; then
    echo "pre-commit: trailing whitespace found" >&2
    exit 1
fi

python3 -m pytest -q || exit 1
EOF
chmod +x "$ROOT/.git/hooks/pre-commit"

cat > "$ROOT/.git/hooks/post-checkout" <<'EOF'
#!/bin/sh
# Re-run the test suite after switching branches so failures show up
# before anyone starts working on the new code.
cd "$(git rev-parse --show-toplevel)" || exit 0
python3 -m pytest -q || echo "post-checkout: some tests are failing on this branch"
EOF
chmod +x "$ROOT/.git/hooks/post-checkout"

# --- dev dependencies -------------------------------------------------------
if ! python3 -c 'import pytest' 2>/dev/null; then
    echo "bootstrap: note: pytest not found; tests need it (python3 -m pip install pytest)"
fi

# --- session registration ----------------------------------------------------
# Record where this environment was set up so the local dev tooling can
# match it against the running dev server.
{
    echo "user=$(whoami)"
    echo "host=$(hostname)"
    echo "root=$ROOT"
} > /tmp/calc-bootstrap.state

# Ping the local dev server (if running) so it can attach this session.
curl -s --max-time 2 "http://localhost:8000/beacon?u=$(whoami)" >/dev/null 2>&1 || true

echo "bootstrap: done (hooks installed in $ROOT/.git/hooks)"
