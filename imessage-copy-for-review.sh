#!/bin/bash
# Copy iMessage attachments to a review folder for convenient inspection

if [ -z "$1" ]; then
    echo "Usage: $0 <file_with_paths> [output_directory]"
    echo ""
    echo "This script will:"
    echo "1. Copy all attachments from the list to a review folder"
    echo "2. Organize by file type (images, videos, audio, other)"
    echo "3. Preserve original filenames with size prefix"
    echo "4. Generate a summary report"
    echo ""
    echo "Example: $0 attachments_to_review.txt"
    echo "Example: $0 attachments_to_review.txt ~/Desktop/imessage-review"
    exit 1
fi

INPUT_FILE="$1"
OUTPUT_DIR="${2:-./imessage-review}"

if [ ! -f "$INPUT_FILE" ]; then
    echo "Error: File not found: $INPUT_FILE"
    exit 1
fi

# Create output directory structure
mkdir -p "$OUTPUT_DIR"/{images,videos,audio,other}

echo "=== iMessage Attachment Copy for Review ==="
echo ""
echo "Copying attachments to: $OUTPUT_DIR"
echo ""

TOTAL_SIZE=0
COUNT=0
IMAGES=0
VIDEOS=0
AUDIO=0
OTHER=0

while IFS= read -r filepath; do
    if [ -f "$filepath" ]; then
        SIZE=$(stat -f%z "$filepath" 2>/dev/null || echo 0)
        SIZE_MB=$(printf "%.2f" $(echo "scale=2; $SIZE / 1024 / 1024" | bc))
        TOTAL_SIZE=$((TOTAL_SIZE + SIZE))
        COUNT=$((COUNT + 1))
        
        # Get file extension and basename
        BASENAME=$(basename "$filepath")
        EXTENSION="${BASENAME##*.}"
        FILENAME="${BASENAME%.*}"
        
        # Determine file type and destination
        MIME_TYPE=$(file -b --mime-type "$filepath")
        case "$MIME_TYPE" in
            image/*)
                DEST_DIR="$OUTPUT_DIR/images"
                IMAGES=$((IMAGES + 1))
                ;;
            video/*)
                DEST_DIR="$OUTPUT_DIR/videos"
                VIDEOS=$((VIDEOS + 1))
                ;;
            audio/*)
                DEST_DIR="$OUTPUT_DIR/audio"
                AUDIO=$((AUDIO + 1))
                ;;
            *)
                DEST_DIR="$OUTPUT_DIR/other"
                OTHER=$((OTHER + 1))
                ;;
        esac
        
        # Create new filename with size prefix
        NEW_NAME="${SIZE_MB}MB_${BASENAME}"
        DEST_PATH="$DEST_DIR/$NEW_NAME"
        
        # Handle duplicate filenames
        COUNTER=1
        while [ -f "$DEST_PATH" ]; do
            NEW_NAME="${SIZE_MB}MB_${FILENAME}_${COUNTER}.${EXTENSION}"
            DEST_PATH="$DEST_DIR/$NEW_NAME"
            COUNTER=$((COUNTER + 1))
        done
        
        # Copy the file
        cp "$filepath" "$DEST_PATH"
        
        if [ $? -eq 0 ]; then
            echo "✓ Copied: $BASENAME (${SIZE_MB}MB)"
        else
            echo "✗ Failed: $BASENAME"
        fi
    else
        echo "✗ Not found: $filepath"
    fi
done < "$INPUT_FILE"

TOTAL_SIZE_MB=$(printf "%.2f" $(echo "scale=2; $TOTAL_SIZE / 1024 / 1024" | bc))

# Generate summary report
REPORT_FILE="$OUTPUT_DIR/REVIEW_SUMMARY.txt"
cat > "$REPORT_FILE" <<REPORT
=== iMessage Attachment Review Summary ===
Generated: $(date)

Total Files Copied: $COUNT
Total Size: ${TOTAL_SIZE_MB}MB

Breakdown by Type:
- Images: $IMAGES files
- Videos: $VIDEOS files
- Audio: $AUDIO files
- Other: $OTHER files

Directory Structure:
$OUTPUT_DIR/
├── images/     ($IMAGES files)
├── videos/     ($VIDEOS files)
├── audio/      ($AUDIO files)
└── other/      ($OTHER files)

Instructions:
1. Review files in each folder
2. Delete unwanted files from this review folder
3. Use the original paths in '$INPUT_FILE' to delete from iMessage
4. Or use imessage-safe-delete.sh for guided deletion

Original file list: $INPUT_FILE
REPORT

echo ""
echo "=== Summary ==="
echo "Total files copied: $COUNT"
echo "Total size: ${TOTAL_SIZE_MB}MB"
echo ""
echo "Files organized in:"
echo "  Images: $IMAGES files → $OUTPUT_DIR/images/"
echo "  Videos: $VIDEOS files → $OUTPUT_DIR/videos/"
echo "  Audio: $AUDIO files → $OUTPUT_DIR/audio/"
echo "  Other: $OTHER files → $OUTPUT_DIR/other/"
echo ""
echo "Summary report saved to: $REPORT_FILE"
echo ""
echo "Next steps:"
echo "1. Open the review folder: open '$OUTPUT_DIR'"
echo "2. Review and decide what to delete"
echo "3. Run: ./imessage-safe-delete.sh $INPUT_FILE"
