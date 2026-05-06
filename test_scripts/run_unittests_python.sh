#!/bin/bash

UNRECOVERABLE_ERROR_EXIT_CODE=69

# Environment check
if command -v python3 &> /dev/null; then
    PYTHON_CMD="python3"
elif command -v python &> /dev/null; then
    PYTHON_CMD="python"
else
    printf "Error: Python interpreter not found. Please install Python 3.12+.\n"
    exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

if ! command -v pip &> /dev/null && ! command -v pip3 &> /dev/null; then
    printf "Error: pip not found. Please install pip.\n"
    exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

if ! command -v pytest &> /dev/null && ! $PYTHON_CMD -m pytest --version &> /dev/null; then
    printf "Error: pytest not found. Please install pytest (pip install pytest).\n"
    exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

if ! command -v psql &> /dev/null; then
    printf "Error: PostgreSQL client (psql) not found. Please install PostgreSQL.\n"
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
if [ -f "requirements.txt" ]; then
  $PYTHON_CMD -m pip install -r requirements.txt --quiet 2>/dev/null
fi

# Reset test database
TEST_DB_NAME="${TEST_DATABASE_NAME:-mealforge_test}"
if [ "${VERBOSE:-}" -eq 1 ] 2>/dev/null; then
  printf "Resetting test database: $TEST_DB_NAME\n"
fi

dropdb --if-exists "$TEST_DB_NAME" 2>/dev/null
createdb "$TEST_DB_NAME" 2>/dev/null
if [ $? -ne 0 ]; then
  printf "Error: Failed to create test database '$TEST_DB_NAME'. Ensure PostgreSQL is running.\n"
  exit $UNRECOVERABLE_ERROR_EXIT_CODE
fi

# Run alembic migrations if alembic.ini exists
if [ -f "alembic.ini" ]; then
  DATABASE_URL="postgresql://localhost/$TEST_DB_NAME" alembic upgrade head 2>/dev/null
fi

# Run unit tests
export DATABASE_URL="postgresql://localhost/$TEST_DB_NAME"
output=$($PYTHON_CMD -m pytest -x --tb=short 2>&1)
exit_code=$?
printf "%s\n" "$output"
exit $exit_code
