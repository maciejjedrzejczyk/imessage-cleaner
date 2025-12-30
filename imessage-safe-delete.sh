#!/bin/bash
# Safely delete iMessage attachments with confirmation

if [ -z "$1" ]; then
    echo "Usage: $0 <file_with_paths> [--auto]"
    echo ""
    echo "This script will:"
    echo "1. Show you each file and its size"
    echo "2. Ask for confirmation before deletion (or auto-delete with --auto)"
    echo "3. Move files to trash instead of permanent deletion"
    echo ""
    echo "Options:"
    echo "  --auto    Automatically delete all files without prompting"
    echo ""
    echo "Examples:"
    echo "  $0 attachments_to_review.txt          # Interactive mode"
    echo "  $0 attachments_to_review.txt --auto   # Auto-delete all"
    exit 1
fi

INPUT_FILE="$1"
AUTO_MODE=false

# Check for --auto flag
if [ "$2" = "--auto" ]; then
    AUTO_MODE=true
fi

if [ ! -f "$INPUT_FILE" ]; then
    echo "Error: File not found: $INPUT_FILE"
    exit 1
fi

echo "=== Safe iMessage Attachment Deletion ==="
echo ""
if [ "$AUTO_MODE" = true ]; then
    echo "AUTO MODE: All files will be deleted automatically"
    echo ""
fi
echo "IMPORTANT: Close Messages app before proceeding!"
echo "Press Enter to continue or Ctrl+C to cancel..."
read

TOTAL_SIZE=0
COUNT=0
DELETED=0
SKIPPED=0
FAILED=0

while IFS= read -r filepath; do
    if [ -f "$filepath" ]; then
        SIZE=$(stat -f%z "$filepath" 2>/dev/null || echo 0)
        SIZE_MB=$(echo "scale=2; $SIZE / 1024 / 1024" | bc)
        TOTAL_SIZE=$((TOTAL_SIZE + SIZE))
        COUNT=$((COUNT + 1))
        
        echo ""
        echo "File $COUNT: $(basename "$filepath")"
        echo "Size: ${SIZE_MB}MB"
        echo "Path: $filepath"
        
        # Auto mode or ask for confirmation
        if [ "$AUTO_MODE" = true ]; then
            response="y"
            echo "Action: Auto-deleting..."
        else
            echo -n "Delete this file? (y/n/q to quit): "
            read -r response </dev/tty
        fi
        
        case "$response" in
            [yY])
                # Move to trash instead of rm
                osascript -e "tell application \"Finder\" to delete POSIX file \"$filepath\"" 2>/dev/null
                if [ $? -eq 0 ]; then
                    echo "✓ Moved to trash"
                    DELETED=$((DELETED + 1))
                else
                    echo "✗ Failed to delete"
                    FAILED=$((FAILED + 1))
                fi
                ;;
            [qQ])
                echo "Quitting..."
                break
                ;;
            *)
                echo "Skipped"
                SKIPPED=$((SKIPPED + 1))
                ;;
        esac
    fi
done < "$INPUT_FILE"

TOTAL_SIZE_MB=$(echo "scale=2; $TOTAL_SIZE / 1024 / 1024" | bc)
echo ""
echo "=== Summary ==="
echo "Total files processed: $COUNT"
echo "Deleted: $DELETED"
echo "Skipped: $SKIPPED"
echo "Failed: $FAILED"
echo "Total size: ${TOTAL_SIZE_MB}MB"
echo ""
echo "Remember to empty trash to free up space!"
echo "You may need to restart Messages app for changes to sync to iCloud."
