# claude-statusline

A small status line for [Claude Code](https://code.claude.com/docs/en/statusline).

```
ship-skill · Opus 5.6 · 42%/1M · 5h 24% (resets 14:36) · 7d 81% (resets Tue 23:56)
```

From left to right:

- project name: the git repository's root directory, even in a worktree or subdirectory (outside git, the current directory)
- current model
- context window used, and its size
- 5-hour and 7-day subscription usage, with local reset times

Percentages are green below 50%, yellow from 50% and red from 80%.

## Install

Requires `jq` at `/usr/bin/jq`. If yours is elsewhere, change the path in the script.

```sh
cp statusline.sh ~/.claude/statusline.sh
chmod +x ~/.claude/statusline.sh
```

Then add this to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/statusline.sh"
  }
}
```

## Notes

Claude Code only provides subscription usage on claude.ai subscription plans, and only after a session's first response. Until then the line shows "usage: waiting for first response".
