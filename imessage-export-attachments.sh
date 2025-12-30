#!/bin/bash
# Export attachment file paths for review before deletion

DB_PATH="$HOME/Library/Messages/chat.db"
OUTPUT_FILE="attachments_to_review.txt"

if [ -z "$1" ]; then
    echo "Usage: $0 <contact_identifier> [min_size_mb]"
    echo ""
    echo "Example: $0 '+1234567890' 5"
    echo "This will list all attachments larger than 5MB for that contact"
    exit 1
fi

CONTACT="$1"
MIN_SIZE_MB="${2:-0}"
MIN_SIZE_BYTES=$((MIN_SIZE_MB * 1024 * 1024))

echo "Exporting attachment paths for: $CONTACT (min size: ${MIN_SIZE_MB}MB)"
echo ""

sqlite3 "$DB_PATH" <<EOF > "$OUTPUT_FILE"
SELECT 
    attachment.filename
FROM chat
JOIN chat_message_join ON chat.ROWID = chat_message_join.chat_id
JOIN message ON chat_message_join.message_id = message.ROWID
JOIN message_attachment_join ON message.ROWID = message_attachment_join.message_id
JOIN attachment ON message_attachment_join.attachment_id = attachment.ROWID
WHERE chat.chat_identifier = '$CONTACT'
    AND attachment.total_bytes >= $MIN_SIZE_BYTES
    AND attachment.filename IS NOT NULL
ORDER BY attachment.total_bytes DESC;
EOF

# Convert ~/Library paths to full paths
sed -i '' 's|^~|'"$HOME"'|g' "$OUTPUT_FILE"

echo "Exported $(wc -l < "$OUTPUT_FILE" | tr -d ' ') attachment paths to: $OUTPUT_FILE"
echo ""
echo "Review the file, then you can:"
echo "1. Delete individual files: rm 'path/to/file'"
echo "2. Delete all listed files: cat $OUTPUT_FILE | xargs rm"
echo ""
echo "WARNING: Make a backup first! Consider copying the Messages folder:"
echo "cp -r ~/Library/Messages ~/Library/Messages.backup"
