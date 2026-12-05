#!/bin/bash
# Behind master, no conflict, CI tests the pull_request merge ref, manifest default.
set -euo pipefail
exec bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_shared/babysit-fixture.sh" merge ''
