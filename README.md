# Vaulter

Compress a folder, encrypt it with AES-256, and move the result to a destination. Restore it back with a single command.

## Prerequisites

- `gpg` (`brew install gnupg`)
- `pv` (optional, for progress bars — `brew install pv`)

## Setup

```bash
cp .env.example .env
chmod +x backup.sh restore.sh
```

## Configuration

All `.env` variables are **optional**. If a variable is empty or not set, the script will prompt you interactively.

| Variable | Used by | Description |
|---|---|---|
| `BACKUP_SOURCE` | `backup.sh` | Path to the folder to back up |
| `BACKUP_DEST` | `backup.sh` | Where to move the encrypted file |
| `RESTORE_SOURCE` | `restore.sh` | Path to the `.gpg` file to restore |
| `RESTORE_DEST` | `restore.sh` | Where to extract the restored backup |

Example `.env` with everything pre-configured:

```
BACKUP_SOURCE=/Users/yourname/Files
BACKUP_DEST=/Users/yourname/Documents
RESTORE_SOURCE=/Users/yourname/Documents/Files-2026-02-09.tar.gz.gpg
RESTORE_DEST=/Users/yourname/Restored
```

Example `.env` for interactive mode (prompts for everything):

```
BACKUP_SOURCE=
BACKUP_DEST=
RESTORE_SOURCE=
RESTORE_DEST=
```

You can mix and match — set some variables and leave others empty.

## Backup

```bash
./backup.sh
```

1. Asks for an encryption passphrase (with confirmation)
2. Compresses the source folder into a `.tar.gz` archive
3. Encrypts it with AES-256
4. Removes the unencrypted archive
5. Moves the encrypted `.gpg` file to the destination

Output file: `<folder-name>-YYYY-MM-DD.tar.gz.gpg`

## Restore

```bash
./restore.sh
```

1. Asks for the path to the `.gpg` file (if not in `.env`)
2. Asks for the output directory (if not in `.env`)
3. Asks for the decryption passphrase
4. Verifies the passphrase before proceeding
5. Decrypts and decompresses into the output directory
6. Removes the intermediate `.tar.gz` (keeps the original `.gpg` file)

## Progress bars

If `pv` is installed, both scripts show progress bars during compression, encryption, decryption, and decompression. If `pv` is not found, the scripts offer to install it or continue without progress bars.
