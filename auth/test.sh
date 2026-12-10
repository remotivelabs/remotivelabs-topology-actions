#!/usr/bin/env bash
#
# Exercises check-account.sh against a stubbed remotive that answers what $WHOAMI holds.
#
#   bash auth/test.sh

set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

# A remotive that answers `auth whoami` with $WHOAMI, says $WHOAMI_ERROR on stderr and exits with
# $WHOAMI_EXIT
mkdir -p "${work}/bin"
cat > "${work}/bin/remotive" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
[[ "$*" == "auth whoami" ]] || { echo "stub remotive: unexpected $*" >&2; exit 2; }
echo "${WHOAMI}"
[[ -z "${WHOAMI_ERROR:-}" ]] || echo "${WHOAMI_ERROR}" >&2
exit "${WHOAMI_EXIT:-0}"
STUB
chmod +x "${work}/bin/remotive"

# check [VAR=value ...]: check-account.sh with the stub first on PATH; its output and exit code are kept
check() {
  set +e
  env PATH="${work}/bin:${PATH}" "$@" bash "${here}/check-account.sh" > "${work}/stdout" 2>&1
  code=$?
  set -e
}
fail() { echo "FAIL: $1"; echo "--- output"; cat "${work}/stdout"; exit 1; }
prints() { [ "$(cat "${work}/stdout")" = "$1" ] || fail "it does not print exactly '$1'"; }
has() { grep -qF -- "$1" "${work}/stdout" || fail "it does not print '$1'"; }
has_not() { ! grep -qF -- "$1" "${work}/stdout" || fail "it prints '$1'"; }

service_account='{"creator": "Jane Doe", "created": "2025-01-01T12:00:00.000Z", "name": "ci-runner", "roles": ["org/topologyRunner"], "uid": "abc123", "email": "ci-runner@sa.my-project.example.com", "user": {"uid": "abc123", "email": "ci-runner@sa.my-project.example.com", "displayName": "ci-runner"}, "project": "my-project"}'

# A service account: its name and project, and nothing else of the answer
check WHOAMI="${service_account}"
[ "${code}" = 0 ] || fail "it fails for an accepted token"
prints "RemotiveCloud accepts the token of service account ci-runner in project my-project"

# An answer that is no service account's, or no JSON: accepted, not described
check WHOAMI='{"uid": "abc123", "email": "jane.doe@example.com", "displayName": "Jane Doe"}'
[ "${code}" = 0 ] || fail "it fails for an account without a name and a project"
prints "RemotiveCloud accepts the token"
check WHOAMI="Signed in as Jane Doe"
[ "${code}" = 0 ] || fail "it fails for an answer that is not JSON"
prints "RemotiveCloud accepts the token"

# A name or project with a character outside the allowlist is not printed: each case has one of
# its own, and some could be read by the log as a command, on a line of their own or within one
for answer in \
  '{"name": "ci\n::warning::runner", "project": "my-project"}' \
  '{"name": "ci ##[warning]runner", "project": "my-project"}' \
  '{"name": "ci\nrunner", "project": "my-project"}' \
  '{"name": "ci-runner\n", "project": "my-project"}' \
  '{"name": "ci runner", "project": "my-project"}' \
  '{"name": "ci[runner]", "project": "my-project"}' \
  '{"name": "ci::runner", "project": "my-project"}' \
  '{"name": "ci#runner", "project": "my-project"}' \
  '{"name": "ci-runner", "project": "my\n::warning::project"}'; do
  check WHOAMI="${answer}"
  [ "${code}" = 0 ] || fail "it fails for ${answer}"
  prints "RemotiveCloud accepts the token"
done

# Only the first JSON document of the answer is read
check WHOAMI="${service_account}"$'\n''{"name": "other", "project": "other"}'
prints "RemotiveCloud accepts the token of service account ci-runner in project my-project"

# A refused token fails the check with the CLI's error and without its answer
check WHOAMI="Your token is not valid" WHOAMI_ERROR="Failed: Got status code: 401" WHOAMI_EXIT=1
[ "${code}" != 0 ] || fail "it passes when remotive auth whoami fails"
has "Failed: Got status code: 401"
has "::error::remotive auth whoami failed"
has_not "Your token is not valid"
has_not "accepts the token"

# A PATH with bash alone, for the cases where a tool is missing
mkdir -p "${work}/bash-only"
ln -s "$(command -v bash)" "${work}/bash-only/bash"

# Without jq the account is not described
check WHOAMI="${service_account}" PATH="${work}/bin:${work}/bash-only"
[ "${code}" = 0 ] || fail "it fails without jq"
prints "RemotiveCloud accepts the token"

# Without the RemotiveCLI there is nothing to check with
check PATH="${work}/bash-only"
[ "${code}" = 0 ] || fail "it fails without the RemotiveCLI"
prints "The RemotiveCLI is not installed (the setup action): the account is not checked"

echo "auth: all cases pass"
