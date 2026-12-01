#!/usr/bin/env bash
# PostToolUse hook: after Claude edits or writes a .js file, report any
# console.log left in it. Exit code 2 sends the message back to Claude
# so it can fix it; exit 0 means everything is fine.

input="$(cat)"

# Extract tool_input.file_path from the JSON on stdin (node is always present for this project).
file_path="$(printf '%s' "$input" | node -e '
  let d = "";
  process.stdin.on("data", c => d += c).on("end", () => {
    try { process.stdout.write(JSON.parse(d).tool_input?.file_path || ""); } catch { }
  });
')"

# Only check existing JavaScript files outside node_modules.
case "$file_path" in
  *node_modules*) exit 0 ;;
  *.js|*.cjs|*.mjs) ;;
  *) exit 0 ;;
esac
[ -f "$file_path" ] || exit 0

matches="$(grep -n "console\.log" "$file_path")"
if [ -n "$matches" ]; then
  {
    echo "console.log found in $file_path (see the logging-standards skill):"
    echo "$matches"
    echo "Remove it unless it is the server startup message."
  } >&2
  exit 2
fi
exit 0
