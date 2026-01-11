#!/bin/bash
# Auto-format hook for Claude Code
# Reads JSON from stdin and formats the file based on extension

# Read JSON input from stdin
input=$(cat)

# Extract file_path from JSON using Python (more reliable than jq for complex paths)
file_path=$(echo "$input" | python3 -c "import json,sys; data=json.load(sys.stdin); print(data.get('tool_input',{}).get('file_path',''))" 2>/dev/null)

# Exit if no file path
if [ -z "$file_path" ] || [ ! -f "$file_path" ]; then
    exit 0
fi

# Get file extension
ext="${file_path##*.}"

# Format based on extension
case "$ext" in
    py)
        ruff format --quiet "$file_path" 2>/dev/null || true
        ;;
    ts|tsx|js|jsx|json|css|scss|html|md|yaml|yml)
        prettier --write "$file_path" 2>/dev/null || true
        ;;
    go)
        gofmt -w "$file_path" 2>/dev/null || true
        ;;
    rs)
        rustfmt "$file_path" 2>/dev/null || true
        ;;
esac

exit 0
