#!/bin/bash

# This script renames MP3 files based on their metadata.
# Usage:
#   ./rename_mp3s.sh --files <file1.mp3> <file2.mp3> ...
#   ./rename_mp3s.sh --files <file1.mp3> <file2.mp3> ... --doit

# --- Configuration ---
DO_IT=false
FILES_TO_PROCESS=()
RENAMED_COUNT=0
PROCESSED_COUNT=0
IGNORED_COUNT=0

# --- Script Logic ---

# Check if exiftool is installed
if ! command -v exiftool &> /dev/null; then
    echo "Error: exiftool is not installed." >&2
    echo "Please install it to read MP3 metadata." >&2
    echo "On macOS with Homebrew, run: brew install exiftool" >&2
    exit 1
fi

# --- Argument Parsing ---
if [[ "$1" != "--files" ]]; then
  echo "Usage: $0 --files <file1.mp3> [file2.mp3 ...]".
  exit 1
fi

shift # consume "--files"

while (( "$#" )); do
  if [[ "$1" == "--doit" ]]; then
    DO_IT=true
  else
    FILES_TO_PROCESS+=("$1")
  fi
  shift
done

if [ ${#FILES_TO_PROCESS[@]} -eq 0 ]; then
    echo "Error: No files specified after --files flag."
    exit 1
fi


if [ "$DO_IT" = true ]; then
  echo "--- Rename mode enabled ---"
else
  echo "--- Dry run mode ---"
  echo "No files will be renamed. Pass --doit to rename files."
fi


# --- Main Processing Loop ---
for old_filename in "${FILES_TO_PROCESS[@]}"; do
  # Ensure we don't process a file that doesn't exist
  if [ ! -e "$old_filename" ]; then
    echo "Warning: File not found: $old_filename"
    continue
  fi

  ((PROCESSED_COUNT++))

  # Read metadata using exiftool. -s3 prints the bare value.
  artist=$(exiftool -s3 -Artist "$old_filename")
  title=$(exiftool -s3 -Title "$old_filename")

  # --- Construct the new filename ---
  new_filename_base=""

  if [[ -n "$artist" ]]; then
    new_filename_base+="$artist"
  else
    new_filename_base+="Unknown Artist"
  fi

  if [[ -n "$title" ]]; then
    new_filename_base+=" - $title"
  else
    new_filename_base+=" - ${old_filename%.*}"
  fi

  # --- Sanitize and Finalize ---
  # Remove characters that are problematic in filenames
  sanitized_base=$(echo "$new_filename_base" | tr -d '/\\:*?"<>|')

  new_filename="${sanitized_base}.mp3"

  # --- Output and Rename ---
  if [[ "$old_filename" != "$new_filename" ]]; then
    echo "'$old_filename' -> '$new_filename'"
    if [ "$DO_IT" = true ]; then
      mv -n "$old_filename" "$new_filename"
      ((RENAMED_COUNT++))
    fi
  else
    ((IGNORED_COUNT++))
  fi
done

# --- Summary ---
echo "--- Script finished ---"
echo "Processed: $PROCESSED_COUNT files."
if [ "$DO_IT" = true ]; then
  echo "Renamed:   $RENAMED_COUNT files."
else
  echo "Renamed:   0 files (dry run)."
fi
echo "Ignored:   $IGNORED_COUNT files (no change)."
