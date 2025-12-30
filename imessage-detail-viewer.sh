#!/bin/bash
# View detailed attachments for a specific conversation

DB_PATH="$HOME/Library/Messages/chat.db"

if [ -z "$1" ]; then
    echo "Usage: $0 <contact_identifier>"
    echo ""
    echo "Example: $0 '+1234567890' or $0 'user@icloud.com'"
    echo ""
    echo "To see all contact identifiers, run imessage-analyzer.sh first"
    exit 1
fi

CONTACT="$1"

echo "=== Attachments for: $CONTACT ==="
echo ""

sqlite3 -header -column "$DB_PATH" <<EOF
SELECT 
    attachment.ROWID as ID,
    attachment.filename as Filename,
    attachment.mime_type as Type,
    ROUND(attachment.total_bytes / 1024.0 / 1024.0, 2) as 'Size_MB',
    datetime(message.date/1000000000 + strftime('%s', '2001-01-01'), 'unixepoch', 'localtime') as Date
FROM chat
JOIN chat_message_join ON chat.ROWID = chat_message_join.chat_id
JOIN message ON chat_message_join.message_id = message.ROWID
JOIN message_attachment_join ON message.ROWID = message_attachment_join.message_id
JOIN attachment ON message_attachment_join.attachment_id = attachment.ROWID
WHERE chat.chat_identifier = '$CONTACT'
    AND attachment.total_bytes > 0
ORDER BY attachment.total_bytes DESC;
EOF

echo ""
echo "To export this list to CSV, run:"
echo "$0 '$CONTACT' > attachments_${CONTACT//[^a-zA-Z0-9]/_}.csv"
