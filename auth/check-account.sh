#!/usr/bin/env bash
#
# Checks the token against RemotiveCloud with the RemotiveCLI, when it is installed, and says
# which account it is. `remotive auth whoami` also answers with the person who created the
# account, the account's email and its roles, and a workflow's log can be public: only the
# account's name and project are printed.

set -euo pipefail

if ! command -v remotive >/dev/null; then
  echo "The RemotiveCLI is not installed (the setup action): the account is not checked"
  exit 0
fi

# A token that RemotiveCloud refuses fails here. The CLI's answer is not printed then either;
# its error is. TERM=dumb keeps colour codes out of the answer when the job forces colour.
if ! answer=$(TERM=dumb remotive auth whoami); then
  echo "::error::remotive auth whoami failed, see its error above: the token is not confirmed"
  exit 1
fi

# A service account has a name and a project, and only plain ones are printed. Any other answer
# is not described: another kind of account, a CLI that answers in another format, a name that
# could be read as a command by the log, or a runner without jq.
account=$(jq -ern '
  first(inputs) | select(type == "object") | [.name, .project]
  | select(all(.[]; type == "string" and test("\\A[A-Za-z0-9._-]+\\z")))
  | "\(.[0]) in project \(.[1])"
' <<<"${answer}" 2>/dev/null || true)

if [[ -n "${account}" ]]; then
  echo "RemotiveCloud accepts the token of service account ${account}"
else
  echo "RemotiveCloud accepts the token"
fi
