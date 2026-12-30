#!/bin/sh
# As install.sh, but it asks about the other machine only when something is missing there,
# and about the memory (256 MB) only until the answer was yes.
exec sh "$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/install.sh" --update
