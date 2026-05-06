#!/bin/bash

UNRECOVERABLE_ERROR_EXIT_CODE=69

# Environment check
if ! command -v node &> /dev/null; then
    printf "Error: Node.js not found. Please install Node.js 18+ (https://nodejs.org).\n"
    exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

if ! command -v npm &> /dev/null; then
    printf "Error: npm not found. Please install npm.\n"
    exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

# Argument validation
if [ -z "$1" ]; then
  printf "Error: No build folder name provided.\n"
  printf "Usage: $0 <build_folder_name> <conformance_tests_folder>\n"
  exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

if [ -z "$2" ]; then
  printf "Error: No conformance tests folder name provided.\n"
  printf "Usage: $0 <build_folder_name> <conformance_tests_folder>\n"
  exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

BUILD_SUBFOLDER=".tmp/$1"
CONFORMANCE_SUBFOLDER=".tmp/typescript_conformance"

if [ "${VERBOSE:-}" -eq 1 ] 2>/dev/null; then
  printf "Preparing build subfolder: $BUILD_SUBFOLDER\n"
  printf "Preparing conformance subfolder: $CONFORMANCE_SUBFOLDER\n"
fi

# Stage build output
if [ -d "$BUILD_SUBFOLDER" ]; then
  find "$BUILD_SUBFOLDER" -mindepth 1 -exec rm -rf {} + 2>/dev/null
else
  mkdir -p "$BUILD_SUBFOLDER"
fi

cp -R "$1"/* "$BUILD_SUBFOLDER"

# Stage conformance tests
if [ -d "$CONFORMANCE_SUBFOLDER" ]; then
  find "$CONFORMANCE_SUBFOLDER" -mindepth 1 -exec rm -rf {} + 2>/dev/null
else
  mkdir -p "$CONFORMANCE_SUBFOLDER"
fi

# Copy build output first, then conformance tests on top
cp -R "$1"/* "$CONFORMANCE_SUBFOLDER"
cp -R "$2"/* "$CONFORMANCE_SUBFOLDER"

cd "$CONFORMANCE_SUBFOLDER" 2>/dev/null
if [ $? -ne 0 ]; then
  printf "Error: Conformance folder '$CONFORMANCE_SUBFOLDER' does not exist.\n"
  exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

# Install dependencies
if [ -f "package.json" ]; then
  npm install --quiet 2>/dev/null
fi

# Run conformance tests with vitest
output=$(npx vitest run 2>&1)
exit_code=$?

# Check for 0 tests ran
if echo "$output" | grep -q "no test files found\|No test files found"; then
  printf "%s\n" "$output"
  printf "Error: No conformance tests were discovered.\n"
  exit 1
fi

printf "%s\n" "$output"
exit $exit_code
