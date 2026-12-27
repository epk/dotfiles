#!/usr/bin/env bash
# Evaluate checks for one system, skip outputs already in epk and build the rest. .github/workflows/check.yml calls it.
set -euo pipefail

system=${1:?Usage: build-checks.sh <system>}
checks_json=$(nix eval --json ".#checks.${system}" --apply 'builtins.mapAttrs (_: d: d.outPath)')
entries=$(printf '%s\n' "$checks_json" | jq -r 'to_entries[] | [.key, .value] | @tsv')

uncached=()
summary_rows=""
while IFS=$'\t' read -r name out_path; do
  [ -n "$name" ] || continue
  hash=${out_path#/nix/store/}
  hash=${hash%%-*}
  if curl -fsI --connect-timeout 5 --max-time 10 "https://epk.cachix.org/${hash}.narinfo" >/dev/null 2>&1; then
    echo "cached: ${name} (${out_path})"
    summary_rows="${summary_rows}| \`${name}\` | cached | \`${out_path}\` |\n"
  else
    echo "build:  ${name} (${out_path})"
    uncached+=(".#checks.${system}.${name}")
    summary_rows="${summary_rows}| \`${name}\` | built | \`${out_path}\` |\n"
  fi
done <<EOF
${entries}
EOF

if [ "${#uncached[@]}" -gt 0 ]; then
  nix build --no-link --keep-going "${uncached[@]}"
else
  echo "All checks for ${system} are already cached in epk."
fi

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    printf '### Checks (%s)\n\n' "$system"
    printf '| Check | Status | Store path |\n| --- | --- | --- |\n'
    printf '%b' "$summary_rows"
  } >>"$GITHUB_STEP_SUMMARY"
fi
