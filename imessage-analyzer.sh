#!/bin/bash
# iMessage Storage Analyzer
# Analyzes iMessage database to find storage-heavy conversations

DB_PATH="$HOME/Library/Messages/chat.db"
ATTACHMENTS_PATH="$HOME/Library/Messages/Attachments"

if [ ! -f "$DB_PATH" ]; then
    echo "Error: iMessage database not found at $DB_PATH"
    exit 1
fi

echo "=== iMessage Storage Analysis ==="
echo ""

# 1. Total attachment count and estimated size
echo "1. Overall Statistics:"
sqlite3 -header -column "$DB_PATH" <<EOF
SELECT 
    COUNT(DISTINCT attachment.ROWID) as total_attachments,
    ROUND(SUM(attachment.total_bytes) / 1024.0 / 1024.0, 2) as 'Total_Size_MB'
FROM attachment
WHERE attachment.total_bytes > 0;
EOF

echo ""
echo "2. Top 20 Conversations by Attachment Count:"
echo "-------------------------------------------"
sqlite3 -header -column "$DB_PATH" <<EOF
SELECT 
    chat.chat_identifier as Contact,
    COUNT(attachment.ROWID) as Attachments,
    ROUND(SUM(attachment.total_bytes) / 1024.0 / 1024.0, 2) as 'Size_MB'
FROM chat
JOIN chat_message_join ON chat.ROWID = chat_message_join.chat_id
JOIN message ON chat_message_join.message_id = message.ROWID
JOIN message_attachment_join ON message.ROWID = message_attachment_join.message_id
JOIN attachment ON message_attachment_join.attachment_id = attachment.ROWID
WHERE attachment.total_bytes > 0
GROUP BY chat.ROWID
ORDER BY SUM(attachment.total_bytes) DESC
LIMIT 20;
EOF

echo ""
echo "3. Attachment Types Breakdown:"
echo "------------------------------"
sqlite3 -header -column "$DB_PATH" <<EOF
SELECT 
    CASE 
        WHEN mime_type LIKE 'image/%' THEN 'Images'
        WHEN mime_type LIKE 'video/%' THEN 'Videos'
        WHEN mime_type LIKE 'audio/%' THEN 'Audio'
        ELSE 'Other'
    END as Type,
    COUNT(*) as Count,
    ROUND(SUM(total_bytes) / 1024.0 / 1024.0, 2) as 'Size_MB'
FROM attachment
WHERE total_bytes > 0
GROUP BY Type
ORDER BY SUM(total_bytes) DESC;
EOF

echo ""
echo "Analysis complete!"
