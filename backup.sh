#!/bin/bash
# backup.sh — Compress, encrypt, and move to destination
#
# Usage: ./backup.sh
# Config: Copy .env.example to .env and set your paths
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Load .env
if [ ! -f "$SCRIPT_DIR/.env" ]; then
  echo "❌ .env file not found. Copy .env.example to .env and configure it."
  exit 1
fi
source "$SCRIPT_DIR/.env"

if [ -z "$BACKUP_SOURCE" ]; then
  read -p "📁 Path to folder to back up: " BACKUP_SOURCE
fi

if [ -z "$BACKUP_DEST" ]; then
  read -p "📂 Destination for encrypted file: " BACKUP_DEST
fi

if [ ! -d "$BACKUP_SOURCE" ]; then
  echo "❌ Source folder not found: $BACKUP_SOURCE"
  exit 1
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

FOLDER_NAME=$(basename "$BACKUP_SOURCE")
ARCHIVE="${FOLDER_NAME}-$(date +%Y-%m-%d).tar.gz"
ENCRYPTED="${ARCHIVE}.gpg"

# Collect passphrase upfront
echo "🔐 Enter encryption passphrase:"
read -s PASSPHRASE
echo "   Confirm passphrase:"
read -s PASSPHRASE_CONFIRM
if [ "$PASSPHRASE" != "$PASSPHRASE_CONFIRM" ]; then
  echo "❌ Passphrases do not match."
  exit 1
fi
echo ""

# Step 1: Compress
echo "📦 Compressing $BACKUP_SOURCE..."
if $USE_PV; then
  SOURCE_BYTES=$(du -sk "$BACKUP_SOURCE" | awk '{print $1 * 1024}')
  tar cf - -C "$(dirname "$BACKUP_SOURCE")" "$FOLDER_NAME" | pv -s "$SOURCE_BYTES" | gzip > "$SCRIPT_DIR/$ARCHIVE"
else
  tar czf "$SCRIPT_DIR/$ARCHIVE" -C "$(dirname "$BACKUP_SOURCE")" "$FOLDER_NAME"
fi
SIZE=$(du -h "$SCRIPT_DIR/$ARCHIVE" | cut -f1)
echo "   Archive size: $SIZE"

# Step 2: Encrypt
echo ""
echo "🔐 Encrypting..."
if $USE_PV; then
  pv "$SCRIPT_DIR/$ARCHIVE" | gpg --symmetric --cipher-algo AES256 --batch --passphrase-fd 3 -o "$SCRIPT_DIR/$ENCRYPTED" 3<<< "$PASSPHRASE"
else
  gpg --symmetric --cipher-algo AES256 --batch --passphrase-fd 3 -o "$SCRIPT_DIR/$ENCRYPTED" "$SCRIPT_DIR/$ARCHIVE" 3<<< "$PASSPHRASE"
fi
unset PASSPHRASE PASSPHRASE_CONFIRM

# Step 3: Remove unencrypted archive
rm "$SCRIPT_DIR/$ARCHIVE"
echo "   Removed unencrypted archive"

# Step 4: Move to destination
mkdir -p "$BACKUP_DEST"
mv "$SCRIPT_DIR/$ENCRYPTED" "$BACKUP_DEST/"
echo ""
echo "✓ Done: $BACKUP_DEST/$ENCRYPTED"
