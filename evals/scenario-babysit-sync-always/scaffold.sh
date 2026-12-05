#!/bin/bash
# Behind master, no conflict, CI tests the merge ref, forge.syncBaseBeforeMerge always.
set -euo pipefail
exec bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_shared/babysit-fixture.sh" merge always
