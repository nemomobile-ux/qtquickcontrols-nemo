#!/bin/bash
# Builds the controls and runs the unit tests; GitHub CI runs it in each job of .github/workflows/tests.yml.
# ctest starts the tests through xvfb-run (tests/CMakeLists.txt); QT_QPA_PLATFORM=offscreen still applies.
# Usage: tests/ci.sh plain|asan|valgrind [BUILD_DIR]
set -e
cd "$(dirname "$0")/.."
VARIANT=$1
BUILD_DIR=${2:-build}
FLAGS=""
case "$VARIANT" in
    plain | valgrind) ;;
    asan) FLAGS="-fsanitize=address -fno-omit-frame-pointer" ;;
    *)
        echo "Usage: $0 plain|asan|valgrind [BUILD_DIR]" >&2
        exit 2
        ;;
esac
set -x
cmake -S . -B "$BUILD_DIR" -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_CXX_FLAGS="$FLAGS"
cmake --build "$BUILD_DIR"
export QT_QPA_PLATFORM=offscreen
export ASAN_OPTIONS=detect_leaks=0
if [ "$VARIANT" = valgrind ]; then
    tests/run-valgrind.sh "$BUILD_DIR"
else
    ctest --test-dir "$BUILD_DIR" --output-on-failure
fi
