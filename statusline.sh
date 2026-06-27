#!/bin/bash

# Timeout for all operations (1 second max)
TIMEOUT=1

# Claude Code pipes session JSON on stdin; capture it for context info
INPUT=$(cat)

# Get current directory (basename only for brevity)
DIR=$(basename "$(pwd)")

# Context window usage (percentage + token counts), if provided
CTX_INFO=""
if [[ -n "$INPUT" ]]; then
    CTX_PCT=$(echo "$INPUT" | jq -r '.context_window.used_percentage // empty' 2>/dev/null)
    CTX_USED=$(echo "$INPUT" | jq -r '(.context_window.total_input_tokens // 0) + (.context_window.total_output_tokens // 0)' 2>/dev/null)
    if [[ -n "$CTX_PCT" && "$CTX_PCT" != "null" ]]; then
        # Round percentage to a whole number
        CTX_PCT_R=$(printf '%.0f' "$CTX_PCT" 2>/dev/null || echo "$CTX_PCT")
        if [[ -n "$CTX_USED" && "$CTX_USED" -gt 0 ]] 2>/dev/null; then
            # Abbreviate token count (e.g. 42300 -> 42.3k)
            CTX_USED_H=$(awk -v n="$CTX_USED" 'BEGIN{ if (n>=1000) printf "%.1fk", n/1000; else printf "%d", n }')
            CTX_INFO=" | 🧠 ${CTX_PCT_R}% (${CTX_USED_H})"
        else
            CTX_INFO=" | 🧠 ${CTX_PCT_R}%"
        fi
    fi
fi

# Get current time
TIME=$(date +%H:%M)

# Get git branch and remote if in a git repo
GIT_INFO=""
REMOTE_INFO=""
if timeout $TIMEOUT git rev-parse --git-dir > /dev/null 2>&1; then
    BRANCH=$(timeout $TIMEOUT git branch --show-current 2>/dev/null || timeout $TIMEOUT git rev-parse --short HEAD 2>/dev/null)
    # Check for uncommitted changes (skip if timeout)
    if timeout $TIMEOUT git status --porcelain 2>/dev/null | grep -q .; then
        GIT_INFO=" 🔀 $BRANCH*"
    else
        GIT_INFO=" 🔀 $BRANCH"
    fi

    # Get remote URL and extract owner/repo
    REMOTE_URL=$(timeout $TIMEOUT git remote get-url origin 2>/dev/null)
    if [[ -n "$REMOTE_URL" ]]; then
        # Extract owner/repo from URL (works for both SSH and HTTPS)
        REMOTE_REPO=$(echo "$REMOTE_URL" | sed -E 's#.*/([^/]+/[^/]+)(\.git)?$#\1#' | sed 's/\.git$//')
        REMOTE_INFO=" 📡 $REMOTE_REPO"
    fi
fi

# Combine all elements
echo "📁 $DIR$GIT_INFO$REMOTE_INFO | 🕐 $TIME$CTX_INFO"
