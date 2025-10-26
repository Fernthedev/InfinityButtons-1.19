#!/usr/bin/env sh
# Lightweight Gradle wrapper bootstrap script.
# - Reads distributionUrl from gradle/wrapper/gradle-wrapper.properties
# - Downloads the Gradle distribution ZIP if needed
# - Extracts gradle/wrapper/gradle-wrapper.jar from the ZIP
# - Executes the wrapper JAR with provided arguments

set -eu
PROG="$0"
BASE_DIR="$(cd "$(dirname "$PROG")" && pwd)"
WRAPPER_PROPS="$BASE_DIR/gradle/wrapper/gradle-wrapper.properties"
WRAPPER_DIR="$BASE_DIR/gradle/wrapper"
WRAPPER_JAR="$WRAPPER_DIR/gradle-wrapper.jar"

if [ ! -f "$WRAPPER_PROPS" ]; then
  echo "Missing $WRAPPER_PROPS" >&2
  exit 1
fi

distributionUrl=$(sed -n 's/^distributionUrl=//p' "$WRAPPER_PROPS" | tr -d '\r')
if [ -z "$distributionUrl" ]; then
  echo "Could not read distributionUrl from $WRAPPER_PROPS" >&2
  exit 1
fi

# Create wrapper dir if it doesn't exist
mkdir -p "$WRAPPER_DIR"

# Download and extract gradle-wrapper.jar from distribution if missing
if [ ! -f "$WRAPPER_JAR" ]; then
  echo "gradle-wrapper.jar not found; downloading Gradle distribution to extract wrapper jar..."
  tmpzip="$(mktemp /tmp/gradle-dist.XXXXXX.zip)"
  if command -v curl >/dev/null 2>&1; then
    curl -fSL "$distributionUrl" -o "$tmpzip"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO "$tmpzip" "$distributionUrl"
  else
    echo "Neither curl nor wget found; please install one to bootstrap gradle wrapper." >&2
    exit 2
  fi

  # Extract gradle/wrapper/gradle-wrapper.jar
  if command -v unzip >/dev/null 2>&1; then
    unzip -p "$tmpzip" gradle/wrapper/gradle-wrapper.jar > "$WRAPPER_JAR"
  elif command -v bsdtar >/dev/null 2>&1; then
    bsdtar -xf "$tmpzip" -C "$WRAPPER_DIR" gradle/wrapper/gradle-wrapper.jar
  else
    echo "unzip or bsdtar required to extract gradle-wrapper.jar from the distribution zip." >&2
    rm -f "$tmpzip"
    exit 3
  fi
  rm -f "$tmpzip"
  echo "Extracted $WRAPPER_JAR"
fi

# Find java
if [ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/java" ]; then
  _java="$JAVA_HOME/bin/java"
else
  _java="$(command -v java || true)"
fi
if [ -z "$_java" ]; then
  echo "Java not found. Please install Java and set JAVA_HOME or ensure 'java' is on PATH." >&2
  exit 4
fi

exec "$_java" -jar "$WRAPPER_JAR" "$@"

