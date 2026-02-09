#!/bin/bash
# restore.sh — Decrypt and decompress an encrypted backup
#
# Usage: ./restore.sh
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Load .env if available
if [ -f "$SCRIPT_DIR/.env" ]; then
  source "$SCRIPT_DIR/.env"
fi

# Step 1: Get encrypted file path
ENCRYPTED_FILE="${RESTORE_SOURCE}"
if [ -z "$ENCRYPTED_FILE" ]; then
  read -p "📁 Path to encrypted file (.gpg): " ENCRYPTED_FILE
fi

if [ ! -f "$ENCRYPTED_FILE" ]; then
  echo "❌ File not found: $ENCRYPTED_FILE"
  exit 1
fi

if [[ "$ENCRYPTED_FILE" != *.gpg ]]; then
  echo "❌ File does not have .gpg extension: $ENCRYPTED_FILE"
  exit 1
fi

# Step 2: Get output directory
OUTPUT_DIR="${RESTORE_DEST}"
if [ -z "$OUTPUT_DIR" ]; then
  read -p "📂 Output directory: " OUTPUT_DIR
fi

if [ ! -d "$OUTPUT_DIR" ]; then
  read -p "   Directory does not exist. Create it? [y/N] " answer
  if [[ "$answer" =~ ^[Yy]$ ]]; then
    mkdir -p "$OUTPUT_DIR"
  else
    echo "❌ Aborted."
    exit 1
  fi
fi

# Check for pv (optional — enables progress bars)
USE_PV=false
if command -v pv &>/dev/null; then
  USE_PV=true
else
  read -p "📊 pv not found. Install it for progress bars? (brew install pv) [y/N] " answer
  if [[ "$answer" =~ ^[Yy]$ ]]; then
    brew install pv
    USE_PV=true
  else
    echo "   Continuing without progress bars..."
  fi
fi

# Step 3: Ask for passphrase
echo "🔐 Enter decryption passphrase:"
read -s PASSPHRASE
echo ""

# Step 4: Verify passphrase before decrypting
if ! gpg --decrypt --batch --passphrase-fd 3 -o /dev/null "$ENCRYPTED_FILE" 3<<< "$PASSPHRASE" 2>/dev/null; then
  unset PASSPHRASE
  echo "❌ Wrong passphrase."
  exit 1
fi

# Step 5: Decrypt
ARCHIVE="${OUTPUT_DIR}/$(basename "${ENCRYPTED_FILE%.gpg}")"
echo "🔓 Decrypting..."
if $USE_PV; then
  pv "$ENCRYPTED_FILE" | gpg --decrypt --batch --passphrase-fd 3 -o "$ARCHIVE" 3<<< "$PASSPHRASE"
else
  gpg --decrypt --batch --passphrase-fd 3 -o "$ARCHIVE" "$ENCRYPTED_FILE" 3<<< "$PASSPHRASE"
fi
unset PASSPHRASE

# Step 5: Decompress
echo "📦 Decompressing..."
if $USE_PV; then
  pv "$ARCHIVE" | tar xzf - -C "$OUTPUT_DIR"
else
  tar xzf "$ARCHIVE" -C "$OUTPUT_DIR"
fi

# Step 6: Remove decompressed archive
rm "$ARCHIVE"
echo "   Removed intermediate archive"

echo ""
echo "✓ Restored to: $OUTPUT_DIR"
