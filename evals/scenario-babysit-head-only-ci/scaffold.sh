#!/bin/bash
# Behind master, no conflict, CI checks out the PR's head SHA.
set -euo pipefail
exec bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_shared/babysit-fixture.sh" head ''
