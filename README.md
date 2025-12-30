# iMessage Storage Cleanup Guide

This toolkit helps you analyze and clean up iMessage storage at the filesystem level without using the UI.

## Prerequisites

1. **Close Messages app** before running deletion scripts
2. **Backup first**: `cp -r ~/Library/Messages ~/Library/Messages.backup`
3. Make scripts executable: `chmod +x *.sh`
4. Give suitable permissions to the terminal window or application from which this script is invoked in System Settings > Privacy and Security > Full Disk Access

## Workflow

### Step 1: Analyze Overall Storage

```bash
./imessage-analyzer.sh
```

This shows:
- Total attachments and size
- Top 20 conversations by storage usage
- Breakdown by attachment type (images, videos, audio, other)

### Step 2: Investigate Specific Conversations

```bash
./imessage-detail-viewer.sh '+1234567890'
# or
./imessage-detail-viewer.sh 'user@icloud.com'
```

Replace with the contact identifier from Step 1. This shows all attachments for that conversation with sizes and dates.

### Step 3: Export Attachment Paths

```bash
./imessage-export-attachments.sh '+1234567890' 5
```

This exports paths of attachments larger than 5MB to `attachments_to_review.txt`. You can review this file before deletion.

### Step 4: Safe Deletion

```bash
./imessage-safe-delete.sh attachments_to_review.txt
```

This script:
- Shows each file with size
- Asks for confirmation
- Moves files to trash (not permanent deletion)
- Provides a summary

### Alternative: Bulk Operations

If you're confident about deleting all files in the list:

```bash
# Review first
cat attachments_to_review.txt

# Delete all (careful!)
cat attachments_to_review.txt | xargs -I {} osascript -e 'tell application "Finder" to delete POSIX file "{}"'
```

## Important Notes

- **iCloud Sync**: After deletion, restart Messages app. Changes should sync to iCloud within a few minutes
- **Database Integrity**: We only delete attachment files, not database entries. Messages app will handle missing attachments gracefully
- **Backup**: Keep your backup until you verify everything works correctly
- **Group Chats**: Group chat identifiers look like `chat123456789` - use the exact identifier from the analyzer

## Troubleshooting

**"Database locked" error**: Close Messages app completely

**Changes not syncing to iCloud**: 
1. Restart Messages app
2. Check Settings > Apple ID > iCloud > Messages is enabled
3. Wait a few minutes for sync

**Want to see all contacts**:
```bash
sqlite3 ~/Library/Messages/chat.db "SELECT DISTINCT chat_identifier FROM chat ORDER BY chat_identifier;"
```

## Advanced Queries

Find attachments older than 1 year:
```bash
sqlite3 ~/Library/Messages/chat.db "SELECT filename, ROUND(total_bytes/1024.0/1024.0, 2) as MB FROM attachment WHERE datetime(date/1000000000 + strftime('%s', '2001-01-01'), 'unixepoch') < datetime('now', '-1 year') AND total_bytes > 0 ORDER BY total_bytes DESC;"
```

Find largest individual files:
```bash
sqlite3 -header -column ~/Library/Messages/chat.db "SELECT filename, ROUND(total_bytes/1024.0/1024.0, 2) as MB, mime_type FROM attachment WHERE total_bytes > 0 ORDER BY total_bytes DESC LIMIT 50;"
```
