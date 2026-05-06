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
  printf "Usage: $0 <build_folder_name>\n"
  exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

BUILD_SUBFOLDER=".tmp/$1"

if [ "${VERBOSE:-}" -eq 1 ] 2>/dev/null; then
  printf "Preparing build subfolder: $BUILD_SUBFOLDER\n"
fi

# Stage build output
if [ -d "$BUILD_SUBFOLDER" ]; then
  find "$BUILD_SUBFOLDER" -mindepth 1 -exec rm -rf {} + 2>/dev/null
else
  mkdir -p "$BUILD_SUBFOLDER"
fi

cp -R "$1"/* "$BUILD_SUBFOLDER"

cd "$BUILD_SUBFOLDER" 2>/dev/null
if [ $? -ne 0 ]; then
  printf "Error: Build folder '$BUILD_SUBFOLDER' does not exist.\n"
  exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

# Install dependencies
if [ -f "package.json" ]; then
  npm install --quiet 2>/dev/null
fi

# Run unit tests with vitest
output=$(npx vitest run 2>&1)
exit_code=$?
printf "%s\n" "$output"
exit $exit_code
