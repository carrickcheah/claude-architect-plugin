#!/usr/bin/env bash
# Structural validation for the claude-architect plugin.
# Checks only components that exist, so it passes at every build stage.
# Portable to bash 3.2 (stock macOS): no associative arrays.
set -u
fail=0
err() { echo "FAIL: $1"; fail=1; }
ok()  { echo "  ok: $1"; }

# 1. Manifest exists and is valid JSON with required name field
if [ -f .claude-plugin/plugin.json ]; then
  bun -e 'const m=JSON.parse(require("fs").readFileSync(".claude-plugin/plugin.json","utf8")); if(m.name!=="claude-architect") process.exit(1)' \
    && ok "plugin.json valid" || err "plugin.json invalid JSON or wrong name"
else
  err "missing .claude-plugin/plugin.json"
fi

# 2. marketplace.json valid if present
if [ -f .claude-plugin/marketplace.json ]; then
  bun -e 'JSON.parse(require("fs").readFileSync(".claude-plugin/marketplace.json","utf8"))' \
    && ok "marketplace.json valid" || err "marketplace.json invalid JSON"
fi

# 3. Every agent has frontmatter with name: and description:, and no model pin
if [ -d agents ]; then
  for f in agents/*.md; do
    [ -e "$f" ] || continue
    head -1 "$f" | grep -q '^---$' || err "$f: missing frontmatter"
    grep -q '^name:' "$f" || err "$f: missing name:"
    grep -q '^description:' "$f" || err "$f: missing description:"
    grep -q '^model:' "$f" && err "$f: must NOT pin model:"
    ok "$f"
  done
fi

# 4. Every command has description: frontmatter
if [ -d commands ]; then
  for f in commands/*.md; do
    [ -e "$f" ] || continue
    head -1 "$f" | grep -q '^---$' || err "$f: missing frontmatter"
    grep -q '^description:' "$f" || err "$f: missing description:"
    ok "$f"
  done
fi

# 5. SKILL.md has name: and description:
if [ -f skills/ai-solution-architecture/SKILL.md ]; then
  grep -q '^name:' skills/ai-solution-architecture/SKILL.md || err "SKILL.md missing name:"
  grep -q '^description:' skills/ai-solution-architecture/SKILL.md || err "SKILL.md missing description:"
  ok "SKILL.md"
fi

# 6. Domain files: expected objective counts (## headings) and the four markers
for n in 1 2 3 4 5 6 7; do
  case $n in
    1) dname="solution-design"; want=6;;
    2) dname="models-prompting"; want=5;;
    3) dname="integration"; want=8;;
    4) dname="evaluation"; want=6;;
    5) dname="governance"; want=5;;
    6) dname="stakeholder"; want=5;;
    7) dname="developer-productivity"; want=3;;
  esac
  f="skills/ai-solution-architecture/references/domain-$n-$dname.md"
  if [ -f "$f" ]; then
    c=$(grep -c '^## ' "$f")
    if [ "$c" -eq "$want" ]; then ok "$f ($c objectives)"; else err "$f: expected $want objectives, found $c"; fi
    for marker in '\*\*Check:\*\*' '\*\*Anchors:\*\*' '\*\*Red flags' '\*\*Design:\*\*'; do
      m=$(grep -c "$marker" "$f")
      [ "$m" -eq "$want" ] || err "$f: marker $marker appears $m times, expected $want"
    done
  fi
done

# 7. Templates exist once the templates dir exists
if [ -d skills/ai-solution-architecture/references/templates ]; then
  for t in discovery-questions adr architecture-doc review-report; do
    f="skills/ai-solution-architecture/references/templates/$t.md"
    if [ -f "$f" ]; then ok "$f"; else err "missing $f"; fi
  done
fi

# 8. No forbidden package managers anywhere in plugin content
if grep -rn --include='*.md' --include='*.sh' -E '\b(npx|pnpm|bunx)\b|npm (install|run|ci)\b' \
    agents commands skills scripts README.md 2>/dev/null | grep -v 'validate-structure.sh'; then
  err "forbidden package manager reference found (see lines above)"
fi

if [ $fail -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "VALIDATION FAILED"; fi
exit $fail
