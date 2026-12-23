#!/bin/sh
# PadCheck harness: pure-core tests, portable (Linux + macOS).
set -eu
cd "$(dirname "$0")/.."
CC="${CC:-cc}"
"$CC" -std=c11 -Wall -Wextra -Werror -O2 \
  src/padcore.c tests/test_padcore.c -lm -o /tmp/padcheck-test-$$
/tmp/padcheck-test-$$
rm -f /tmp/padcheck-test-$$
