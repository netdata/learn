#!/usr/bin/env bash
# Read-only audit for a project-local SOW setup.
# Reports current state of cwd: is SOW initialized? what's in place? what's missing?
# Never modifies anything.

set -uo pipefail

# Color output if stdout is a tty
if [ -t 1 ]; then
  RED=$'\033[0;31m'
  GREEN=$'\033[0;32m'
  YELLOW=$'\033[1;33m'
  BLUE=$'\033[0;34m'
  GRAY=$'\033[0;90m'
  NC=$'\033[0m'
else
  RED=""; GREEN=""; YELLOW=""; BLUE=""; GRAY=""; NC=""
fi

cwd=$(pwd)
echo "${BLUE}=== SOW audit (cwd=$cwd) ===${NC}"
echo

is_output_reference_skill() {
  local name="$1"
  [ -f ./AGENTS.md ] && awk -v name="$name" '
    BEGIN { in_output = 0; found = 0 }
    /^[[:space:]]*Output\/reference skills:[[:space:]]*$/ { in_output = 1; next }
    /^[[:space:]]*(Runtime input skills|Legacy runtime skills):[[:space:]]*$/ { if (in_output) in_output = 0 }
    /^#{1,6}[[:space:]]/ && $0 !~ /Project Skills/ { if (in_output) in_output = 0 }
    in_output && index($0, ".agents/skills/" name "/") { found = 1 }
    END { exit found ? 0 : 1 }
  ' ./AGENTS.md 2>/dev/null
}

is_legacy_runtime_skill() {
  local name="$1"
  [ -f ./AGENTS.md ] && awk -v name="$name" '
    BEGIN { in_legacy = 0; found = 0 }
    /^[[:space:]]*Legacy runtime skills:[[:space:]]*$/ { in_legacy = 1; next }
    /^[[:space:]]*(Runtime input skills|Output\/reference skills):[[:space:]]*$/ { if (in_legacy) in_legacy = 0 }
    /^#{1,6}[[:space:]]/ && $0 !~ /Project Skills/ && $0 !~ /Legacy runtime skills/ { if (in_legacy) in_legacy = 0 }
    in_legacy && index($0, ".agents/skills/" name "/") { found = 1 }
    END { exit found ? 0 : 1 }
  ' ./AGENTS.md 2>/dev/null
}

list_indexed_skills() {
  awk '
    /^### Project Skills( Index)?[[:space:]]*$/ { in_skills = 1; in_example = 0; next }
    /^###?[[:space:]]|^#[[:space:]]/ { in_skills = 0 }
    !in_skills { next }
    /^[[:space:]]*Example:[[:space:]]*$/ { in_example = 1; next }
    /^[[:space:]]*(Runtime input skills|Legacy runtime skills|Output\/reference skills):[[:space:]]*$/ { in_example = 0; next }
    !in_example && /^[[:space:]]*[-*+][[:space:]]+/ {
      entry = $0
      sub(/^[[:space:]]*[-*+][[:space:]]+/, "", entry)
      sub(/^\[[^]]+\]\(/, "", entry)
      sub(/^`/, "", entry)
      if (match(entry, /^(\.\/)?\.agents\/skills\/[A-Za-z0-9._-]+(\/SKILL\.md|\/)?([`)>[:space:]]|$)/)) {
        dir = substr(entry, 1, RLENGTH)
        sub(/^\.\//, "", dir)
        sub(/[`)>[:space:]]$/, "", dir)
        sub(/\/(SKILL\.md)?$/, "", dir)
        if (!seen[dir]++) print dir
      }
    }
  ' ./AGENTS.md 2>/dev/null
}

read_sow_status() {
  awk '
    function clean(s, a) {
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", s)
      gsub(/`/, "", s)
      gsub(/\*\*/, "", s)
      sub(/^Status:[[:space:]]*/, "", s)
      sub(/^status:[[:space:]]*/, "", s)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", s)
      split(s, a, /[[:space:]|—]+/)
      print a[1]
      exit
    }
    /^Status:[[:space:]]*/ { clean($0) }
    /^status:[[:space:]]*/ { clean($0) }
    /^\*\*Status:\*\*[[:space:]]*/ { clean($0) }
    /^## Status[[:space:]]*$/ { in_status = 1; next }
    in_status && NF { clean($0) }
  ' "$1" 2>/dev/null
}

in_git_worktree=false
if [ "$(git rev-parse --is-inside-work-tree 2>/dev/null)" = true ]; then
  in_git_worktree=true
fi

list_agents_files() {
  local file
  find . -path ./.git -prune -o -type f -name AGENTS.md -print0 2>/dev/null |
    while IFS= read -r -d '' file; do
      if $in_git_worktree; then
        git check-ignore -q -- "$file" 2>/dev/null
        case $? in
          0) continue ;;
          1) ;;
          *) return 1 ;;
        esac
      fi
      printf '%s\0' "$file"
    done
}

list_sensitive_files() {
  local file sow_dir
  for file in ./AGENTS.md ./AGENTS.md.pre-sow.bak ./SKILL.md ./SOW-status.md ./.agents/sow/SOW.template.md; do
    if [ -f "$file" ]; then
      printf '%s\0' "$file"
    fi
  done
  list_agents_files || return 1
  for sow_dir in ./.agents/sow/pending ./.agents/sow/current ./.agents/sow/done ./.agents/sow/specs; do
    if [ -d "$sow_dir" ]; then
      find "$sow_dir" -type f \( -name '*.md' -o -name '*.mdx' \) -print0 2>/dev/null || return 1
    fi
  done
  if [ -d ./.agents/sow/.todo-backup ]; then
    find ./.agents/sow/.todo-backup -maxdepth 1 -type f -name 'TODO*.md' -print0 2>/dev/null || return 1
  fi
  if [ -d ./.agents/skills ]; then
    find ./.agents/skills -type f \( -name '*.md' -o -name '*.mdx' -o -name '*.yaml' -o -name '*.yml' \) -print0 2>/dev/null || return 1
  fi
  if [ "${SOW_AUDIT_SENSITIVE_FULL_HISTORY:-0}" = "1" ]; then
    find . -path ./.git -prune -o -type f \( -name '*.md' -o -name '*.mdx' -o -name '*.rst' -o -name '*.adoc' -o -name '*.txt' -o -name '*.yaml' -o -name '*.yml' \) -print0 2>/dev/null
  elif [ "${SOW_AUDIT_SENSITIVE_CHANGED:-0}" = "1" ] && $in_git_worktree; then
    {
      git diff --name-only --diff-filter=ACMR -z -- 2>/dev/null &&
      git diff --cached --name-only --diff-filter=ACMR -z -- 2>/dev/null &&
      git ls-files -o --exclude-standard -z 2>/dev/null
    } | perl -0ne '
      chomp;
      print "./$_\0" if /\.(md|mdx|rst|adoc|txt|yaml|yml|json|toml|ini|conf|cfg|env|sh|bash|zsh|py|js|jsx|mjs|cjs|ts|tsx|mts|cts|go|rs|c|h|hpp|cpp|java|rb|php|lua|sql)\z/
        || m{(?:^|/)(README|CHANGELOG|CONTRIBUTING|Dockerfile|Makefile)(\..*)?\z};
    ' 2>/dev/null
  fi
}

scan_sensitive_files() {
  perl -e '
    sub is_public_customer_ip {
      my ($ip) = @_;
      my @o = split(/\./, $ip);
      return 0 unless @o == 4;
      return 0 if grep { $_ !~ /^\d+$/ || $_ < 0 || $_ > 255 } @o;
      return 0 if $o[0] == 10;
      return 0 if $o[0] == 172 && $o[1] >= 16 && $o[1] <= 31;
      return 0 if $o[0] == 192 && $o[1] == 168;
      return 0 if $o[0] == 127;
      return 0 if $o[0] == 169 && $o[1] == 254;
      return 0 if $o[0] == 100 && $o[1] >= 64 && $o[1] <= 127;
      return 0 if $o[0] == 0;
      return 0 if $o[0] >= 224;
      return 0 if $o[0] == 192 && $o[1] == 0 && $o[2] == 2;
      return 0 if $o[0] == 198 && $o[1] == 51 && $o[2] == 100;
      return 0 if $o[0] == 203 && $o[1] == 0 && $o[2] == 113;
      return 1;
    }

    sub assignment_pattern {
      my ($key_pattern, $bare_value) = @_;
      # Preserve bare delimiters and keep quoted values intact.
      my $quoted_value = qr/"((?:\\[^\r\n]|[^"\\\r\n])*)"|\x27((?:\x27\x27|[^\x27\r\n])*)\x27/;
      return qr/\b$key_pattern\b["\x27]?\s*[:=]\s*(?:$quoted_value|\x60?($bare_value))/i;
    }

    my $credential_assignment = assignment_pattern(
      qr/(?:pass(?:word)?|passwd|pwd|api[_-]?key|secret|token|client[_-]?secret|private[_-]?key|access[_-]?key)/i,
      qr/[^"\x27\x60\s<>{}\[\]&,]{8,}/,
    );
    my $community_assignment = assignment_pattern(
      qr/(?:snmp[_-]?)?(?:community|community[_-]?string|rocommunity|rwcommunity)/i,
      qr/[^"\x27\x60\s<>{}\[\]]{3,}/,
    );

    sub assignment_values {
      my ($line, $pattern) = @_;
      my @values;
      while ($line =~ /$pattern/g) {
        push @values, $1 // $2 // $3;
      }
      return @values;
    }

    sub is_wrapped_placeholder {
      my ($value) = @_;
      return $value =~ /\A(?:<[a-z][a-z0-9_-]*>|\[(?:redacted|example|placeholder)(?:_[a-z0-9]+)*\])\z/i;
    }

    sub scan_line {
      my ($path, $number, $line, $follows_ip_label) = @_;
      chomp $line;
      my @hits;
      push @hits, "private-key-material" if $line =~ /-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----/;
      push @hits, "aws-access-key" if $line =~ /\b(?:AKIA|ASIA)[0-9A-Z]{16}\b/;
      push @hits, "github-token" if $line =~ /\b(?:github_pat_[A-Za-z0-9_]{20,}|gh[pousr]_[A-Za-z0-9_]{20,})\b/;
      push @hits, "slack-token" if $line =~ /\bxox[baprs]-[A-Za-z0-9-]{20,}\b/;
      push @hits, "openai-key" if $line =~ /\bsk-(?:proj-)?[A-Za-z0-9_-]{20,}\b/;
      push @hits, "google-api-key" if $line =~ /\bAIza[0-9A-Za-z_-]{20,}\b/;
      push @hits, "jwt" if $line =~ /\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b/;
      push @hits, "credentialed-url" if $line =~ m{[a-z][a-z0-9+.-]*://[^/\s:@]+:[^/\s:@]+@}i;
      for my $value ($line =~ /\bBearer\s+([A-Za-z0-9._~+\/=-]{16,})\b/ig) {
        next if $value =~ /\A(?:redacted|example|placeholder)\z/i;
        next if $value =~ /\A(?:(?:redacted|example|placeholder|your)[_-])?(?:(?:access|bearer)[_-]?token|api[_-]?key|token)(?:[_-]here)?\z/i;
        next if $value =~ /\A(?:YOUR_(?:[A-Z][A-Z0-9]*_)+TOKEN|(?:[A-Z][A-Z0-9]*_)+API_KEY)\z/;
        push @hits, "bearer-token";
        last;
      }

      for my $match (assignment_values($line, $credential_assignment)) {
        next if length($match) < 8 || is_wrapped_placeholder($match);
        my $value = lc $match;
        next if $value =~ /^(redacted|example|placeholder|changeme|change-me|xxx|xxxx|null|none|your[_-]?|dummy|sample|fake|test)/ || $value =~ /^\$/ || $value =~ /^(config|settings|options|opts|env|process\.env|os\.environ)\./ || $value =~ /^[a-z_][a-z0-9_.]*(token|secret|key|password)[a-z0-9_.]*$/;
        push @hits, "credential-assignment";
        last;
      }

      for my $match (assignment_values($line, $community_assignment)) {
        next if $match !~ /\S/ || is_wrapped_placeholder($match);
        next if $match =~ /\A(?:redacted|example|placeholder|changeme|change-me|xxx|xxxx|null|none)\z/i;
        push @hits, "snmp-community";
        last;
      }

      if ($line =~ /\b(?:customer|client|tenant|account|organization|org|community[ _-]?member)[ _-](?:name|id|identifier)\b\s*[:=]\s*["'\''`]?([^"'\''`<>\[\]{}][^"'\''`<>\[\]{}]{2,})/i) {
        my $value = $1;
        $value =~ s/^\s+|\s+$//g;
        push @hits, "customer-or-private-identifier" unless $value =~ /^(redacted|example|placeholder|customer-|client-|tenant-|account-|org-|user|none|null)/i;
      }

      for my $domain ($line =~ /\b[A-Z0-9._%+\-]+@([A-Z0-9.\-]+\.[A-Z]{2,})\b/ig) {
        next if $domain =~ /(?:\A|\.)(?:example\.(?:com|org|net)|localhost)\z/i;
        push @hits, "email-address";
        last;
      }

      my $has_ip_context = $line =~ /\b(customer|client|tenant|account|community member|support|production|prod|log|trace|request|source ip|remote ip|x-forwarded-for|host ip)\b/i;
      if ($has_ip_context || $follows_ip_label) {
        while ($line =~ /\b((?:\d{1,3}\.){3}\d{1,3})\b/g) {
          push @hits, "public-ip-address" if is_public_customer_ip($1);
        }
      }

      for my $hit (@hits) {
        print "finding\t$path:$number:$hit\n";
      }
      return $has_ip_context && $line =~ /:\s*\z/;
    }

    # Explicit reads distinguish EOF from a failed open or read. The -n
    # shorthand can exit successfully after skipping unreadable files.
    my %seen;
    local $/ = "\0";
    while (defined(my $file = <STDIN>)) {
      chomp $file;
      next if $seen{$file}++;
      my $path = $file;
      $path =~ s/([\x00-\x1f\x7f])/sprintf("\\x%02x", ord($1))/ge;
      if (!-f $file || !open(my $stream, "<", $file)) {
        print "error\t$path (cannot open file)\n";
        next;
      } else {
        local $/ = "\n";
        my $number = 0;
        my $read_ok = 1;
        my $follows_ip_label = 0;
        while (1) {
          $! = 0;
          my $line = <$stream>;
          if (!defined $line) {
            $read_ok = !$!;
            last;
          }
          $follows_ip_label = scan_line($path, ++$number, $line, $follows_ip_label);
        }
        if (close($stream) && $read_ok) {
          print "checked\n";
        } else {
          print "error\t$path (cannot read file)\n";
        }
      }
    }
  ' 2>/dev/null
}

# --- Marker check ---
echo "${BLUE}-- initialization marker --${NC}"
if [ -f ./AGENTS.md ]; then
  if grep -q "^Project SOW status: initialized$" ./AGENTS.md 2>/dev/null; then
    echo "  ${GREEN}OK${NC}  marker present in ./AGENTS.md"
    initialized=true
  else
    echo "  ${YELLOW}--${NC}  AGENTS.md exists but marker absent (partial state or not initialized)"
    initialized=false
  fi
else
  echo "  ${RED}--${NC}  ./AGENTS.md does not exist (create or normalize project instructions first, then SOW init)"
  initialized=false
fi
echo

# --- Canonical AGENTS.md sections ---
echo "${BLUE}-- canonical AGENTS.md sections --${NC}"
required_sections=(
  "## Goals"
  "## SOW System"
  "### Roles"
  "### Git Worktrees"
  "### Sensitive Data In Durable Artifacts"
  "### Open-Source Reference Evidence"
  "### Pre-Implementation Gate"
  "### SOW Completion And Commit"
  "### Regressions"
  "### Project Skills"
  "### Specs"
  "### Project-specific overrides"
)
sections_ok=0
sections_missing=0
sensitive_warning_missing=0
if [ -f ./AGENTS.md ]; then
  for s in "${required_sections[@]}"; do
    if grep -qF "$s" ./AGENTS.md 2>/dev/null; then
      echo "  ${GREEN}OK${NC}  $s"
      sections_ok=$((sections_ok + 1))
    else
      echo "  ${RED}--${NC}  $s (missing)"
      sections_missing=$((sections_missing + 1))
    fi
  done
  if grep -qF "CRITICAL: Never write raw sensitive data to durable artifacts." ./AGENTS.md 2>/dev/null; then
    echo "  ${GREEN}OK${NC}  CRITICAL sensitive-data warning"
  else
    echo "  ${RED}--${NC}  CRITICAL sensitive-data warning (missing)"
    sensitive_warning_missing=1
  fi
else
  echo "  ${GRAY}(AGENTS.md not present; skipping section check)${NC}"
fi
echo

# --- All AGENTS.md sensitive-data warnings ---
echo "${BLUE}-- all AGENTS.md sensitive-data warnings --${NC}"
agents_warning_missing=0
agents_warning_checked=0
agents_list_complete=false
while IFS= read -r -d '' f; do
  if [ -z "$f" ]; then
    agents_list_complete=true
    break
  fi
  agents_warning_checked=$((agents_warning_checked + 1))
  if grep -qF "CRITICAL: Never write raw sensitive data to durable artifacts." "$f" 2>/dev/null; then
    echo "  ${GREEN}OK${NC}  $f"
  else
    echo "  ${RED}--${NC}  $f  (missing CRITICAL sensitive-data warning)"
    agents_warning_missing=$((agents_warning_missing + 1))
  fi
done < <(list_agents_files && printf '\0')
if ! $agents_list_complete; then
  echo "  ${RED}--${NC}  AGENTS.md enumeration incomplete"
elif [ "$agents_warning_checked" -eq 0 ]; then
  echo "  ${GRAY}(no AGENTS.md files found)${NC}"
fi
echo

# --- Cross-tool instruction bridges ---
echo "${BLUE}-- cross-tool instruction bridges --${NC}"
bridge_missing=0
if [ -f ./AGENTS.md ]; then
  if [ -L ./CLAUDE.md ] && [ "$(readlink ./CLAUDE.md 2>/dev/null)" = "AGENTS.md" ]; then
    echo "  ${GREEN}OK${NC}  CLAUDE.md -> AGENTS.md"
  else
    echo "  ${RED}--${NC}  CLAUDE.md -> AGENTS.md  (missing or not a relative symlink)"
    bridge_missing=$((bridge_missing + 1))
  fi
  if [ -L ./GEMINI.md ] && [ "$(readlink ./GEMINI.md 2>/dev/null)" = "AGENTS.md" ]; then
    echo "  ${GREEN}OK${NC}  GEMINI.md -> AGENTS.md"
  else
    echo "  ${RED}--${NC}  GEMINI.md -> AGENTS.md  (missing or not a relative symlink)"
    bridge_missing=$((bridge_missing + 1))
  fi
  if [ -d ./.agents/skills ]; then
    echo "  ${GREEN}OK${NC}  .agents/skills/"
  else
    echo "  ${RED}--${NC}  .agents/skills/  (missing; create even when no project skills exist)"
    bridge_missing=$((bridge_missing + 1))
  fi
  if [ -L ./.claude/skills ] && [ "$(readlink ./.claude/skills 2>/dev/null)" = "../.agents/skills" ]; then
    echo "  ${GREEN}OK${NC}  .claude/skills -> ../.agents/skills"
  else
    echo "  ${RED}--${NC}  .claude/skills -> ../.agents/skills  (missing or not a relative symlink)"
    bridge_missing=$((bridge_missing + 1))
  fi
else
  echo "  ${GRAY}(AGENTS.md not present; skipping bridge check)${NC}"
fi
echo

# --- .agents/sow/ directories ---
echo "${BLUE}-- SOW directories --${NC}"
sow_dirs=(specs pending current done)
sow_dir_ok=0
sow_dir_missing=0
empty_sow_dir_missing_keep=0
for d in "${sow_dirs[@]}"; do
  if [ -d ".agents/sow/$d" ]; then
    echo "  ${GREEN}OK${NC}  .agents/sow/$d/"
    sow_dir_ok=$((sow_dir_ok + 1))
    has_entries=$(find ".agents/sow/$d" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l | tr -d ' ')
    if [ "$has_entries" -eq 0 ] && [ ! -f ".agents/sow/$d/.gitkeep" ] && [ ! -f ".agents/sow/$d/.keep" ]; then
      echo "      ${YELLOW}*${NC}  empty directory has no .gitkeep or .keep placeholder"
      empty_sow_dir_missing_keep=$((empty_sow_dir_missing_keep + 1))
    fi
  else
    echo "  ${RED}--${NC}  .agents/sow/$d/  (missing)"
    sow_dir_missing=$((sow_dir_missing + 1))
  fi
done
echo

# --- Project-local framework files ---
echo "${BLUE}-- project-local SOW framework files --${NC}"
framework_missing=0
if [ -f ".agents/sow/SOW.template.md" ]; then
  echo "  ${GREEN}OK${NC}  .agents/sow/SOW.template.md"
  if grep -q "^## Pre-Implementation Gate$" ".agents/sow/SOW.template.md" 2>/dev/null; then
    echo "      ${GREEN}OK${NC}  template includes Pre-Implementation Gate"
    sow_template_pre_impl_missing=0
  else
    echo "      ${RED}--${NC}  template missing ## Pre-Implementation Gate"
    sow_template_pre_impl_missing=1
  fi
  if grep -q "^Sensitive data handling plan:$" ".agents/sow/SOW.template.md" 2>/dev/null && grep -q "^Sensitive data gate:$" ".agents/sow/SOW.template.md" 2>/dev/null; then
    echo "      ${GREEN}OK${NC}  template includes sensitive data gates"
    sow_template_sensitive_gate_missing=0
  else
    echo "      ${RED}--${NC}  template missing sensitive data handling plan or gate"
    sow_template_sensitive_gate_missing=1
  fi
  if grep -q "^Open-source reference evidence:$" ".agents/sow/SOW.template.md" 2>/dev/null; then
    echo "      ${GREEN}OK${NC}  template includes open-source reference evidence"
    sow_template_open_source_reference_missing=0
  else
    echo "      ${RED}--${NC}  template missing open-source reference evidence"
    sow_template_open_source_reference_missing=1
  fi
  if grep -qF "directory name, not a status value" ".agents/sow/SOW.template.md" 2>/dev/null && grep -qF '`completed` is the successful terminal status' ".agents/sow/SOW.template.md" 2>/dev/null && grep -qF "one commit" ".agents/sow/SOW.template.md" 2>/dev/null; then
    echo "      ${GREEN}OK${NC}  template includes completed-status and one-commit close rule"
    sow_template_completion_rule_missing=0
  else
    echo "      ${RED}--${NC}  template missing completed-status or one-commit close rule"
    sow_template_completion_rule_missing=1
  fi
else
  echo "  ${RED}--${NC}  .agents/sow/SOW.template.md  (missing)"
  framework_missing=$((framework_missing + 1))
  sow_template_pre_impl_missing=1
  sow_template_sensitive_gate_missing=1
  sow_template_open_source_reference_missing=1
  sow_template_completion_rule_missing=1
fi
if [ -f ".agents/sow/audit.sh" ]; then
  echo "  ${GREEN}OK${NC}  .agents/sow/audit.sh"
else
  echo "  ${RED}--${NC}  .agents/sow/audit.sh  (missing)"
  framework_missing=$((framework_missing + 1))
fi
echo

# --- SOW counts per status ---
echo "${BLUE}-- SOW counts per status --${NC}"
for d in pending current done; do
  if [ -d ".agents/sow/$d" ]; then
    n=$(find ".agents/sow/$d" -mindepth 1 -maxdepth 1 -name 'SOW-*.md' -type f 2>/dev/null | wc -l | tr -d ' ')
    if [ "$n" -gt 0 ]; then
      echo "  $d: $n"
      find ".agents/sow/$d" -mindepth 1 -maxdepth 1 -name 'SOW-*.md' -type f -printf '    %f\n' 2>/dev/null | sort
    else
      echo "  $d: ${GRAY}(empty)${NC}"
    fi
  fi
done
echo

# --- SOW status/directory consistency ---
echo "${BLUE}-- SOW status/directory consistency --${NC}"
sow_status_mismatch=0
sow_status_missing=0
sow_status_checked=0
for d in pending current done; do
  [ -d ".agents/sow/$d" ] || continue
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    sow_status_checked=$((sow_status_checked + 1))
    status=$(read_sow_status "$f")
    if [ -z "$status" ]; then
      echo "  ${RED}--${NC}  $f  (missing Status: line)"
      sow_status_missing=$((sow_status_missing + 1))
      continue
    fi
    ok=false
    case "$d:$status" in
      pending:open|current:in-progress|current:paused|done:completed|done:closed)
        ok=true
        ;;
    esac
    if $ok; then
      echo "  ${GREEN}OK${NC}  $f  ($status)"
    elif [ "$status" = "done" ]; then
      echo "  ${RED}--${NC}  $f  (Status: done is invalid; use Status: completed in done/. done is the directory name, not a status)"
      sow_status_mismatch=$((sow_status_mismatch + 1))
    elif [ "$status" = "complete" ]; then
      echo "  ${RED}--${NC}  $f  (Status: complete is invalid; use Status: completed in done/)"
      sow_status_mismatch=$((sow_status_mismatch + 1))
    else
      echo "  ${RED}--${NC}  $f  (Status: $status does not match $d/)"
      sow_status_mismatch=$((sow_status_mismatch + 1))
    fi
  done < <(find ".agents/sow/$d" -mindepth 1 -maxdepth 1 -name 'SOW-*.md' -type f 2>/dev/null | sort)
done
if [ "$sow_status_checked" -eq 0 ]; then
  echo "  ${GRAY}(no SOW files found)${NC}"
fi
echo

# --- Current SOW pre-implementation gates ---
echo "${BLUE}-- current SOW pre-implementation gates --${NC}"
current_sow_pre_impl_missing=0
current_sow_pre_impl_checked=0
current_sow_sensitive_gate_missing=0
if [ -d ".agents/sow/current" ]; then
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    current_sow_pre_impl_checked=$((current_sow_pre_impl_checked + 1))
    if grep -q "^## Pre-Implementation Gate$" "$f" 2>/dev/null; then
      echo "  ${GREEN}OK${NC}  $f"
    else
      echo "  ${RED}--${NC}  $f  (missing ## Pre-Implementation Gate before implementation continues)"
      current_sow_pre_impl_missing=$((current_sow_pre_impl_missing + 1))
    fi
    if ! grep -q "^Sensitive data handling plan:$" "$f" 2>/dev/null || ! grep -q "^Sensitive data gate:$" "$f" 2>/dev/null; then
      echo "      ${RED}--${NC}  missing sensitive data handling plan or validation gate"
      current_sow_sensitive_gate_missing=$((current_sow_sensitive_gate_missing + 1))
    fi
  done < <(find ".agents/sow/current" -mindepth 1 -maxdepth 1 -name 'SOW-*.md' -type f 2>/dev/null | sort)
fi
if [ "$current_sow_pre_impl_checked" -eq 0 ]; then
  echo "  ${GRAY}(no current SOW files found)${NC}"
fi
echo

# --- Regression section placement ---
echo "${BLUE}-- regression section placement --${NC}"
regression_order_violations=0
regression_order_checked=0
for d in pending current done; do
  [ -d ".agents/sow/$d" ] || continue
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    result=$(awk '
      /^## Regression - [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]([[:space:]]|$)/ && !first_reg { first_reg = NR }
      /^## (Outcome|[Ll]essons [Ee]xtracted|Followup|Follow-up)$/ { if (NR > last_tail) last_tail = NR }
      END {
        if (!first_reg) {
          exit
        }
        if (last_tail && first_reg < last_tail) {
          print "bad:" first_reg ":" last_tail
        } else {
          print "ok:" first_reg ":" last_tail
        }
      }
    ' "$f")
    [ -z "$result" ] && continue
    regression_order_checked=$((regression_order_checked + 1))
    status=${result%%:*}
    details=${result#*:}
    if [ "$status" = "ok" ]; then
      echo "  ${GREEN}OK${NC}  $f  (Regression section is appended)"
    else
      first_reg=${details%%:*}
      last_tail=${details#*:}
      echo "  ${RED}--${NC}  $f  (Regression section starts at line $first_reg before original tail section ending at line $last_tail; append regressions to the end)"
      regression_order_violations=$((regression_order_violations + 1))
    fi
  done < <(find ".agents/sow/$d" -mindepth 1 -maxdepth 1 -name 'SOW-*.md' -type f 2>/dev/null | sort)
done
if [ "$regression_order_checked" -eq 0 ]; then
  echo "  ${GRAY}(no regression sections found)${NC}"
fi
echo

# --- Mirrored open-source reference evidence ---
echo "${BLUE}-- mirrored open-source reference evidence --${NC}"
mirror_path_violations=0
mirror_path_checked=0
for d in pending current done; do
  [ -d ".agents/sow/$d" ] || continue
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    mirror_path_checked=$((mirror_path_checked + 1))
    if grep -Eq '/(home|Users|opt|tmp|var/tmp)/.*/(repos|mirrors)/' "$f" 2>/dev/null; then
      echo "  ${RED}--${NC}  $f  (uses a local mirror absolute path; cite owner/repo @ commit plus repo-relative path)"
      mirror_path_violations=$((mirror_path_violations + 1))
    fi
  done < <(find ".agents/sow/$d" -mindepth 1 -maxdepth 1 -name 'SOW-*.md' -type f 2>/dev/null | sort)
done
if [ "$mirror_path_checked" -eq 0 ]; then
  echo "  ${GRAY}(no SOW files found)${NC}"
elif [ "$mirror_path_violations" -eq 0 ]; then
  echo "  ${GREEN}OK${NC}  checked $mirror_path_checked SOW file(s); mirrored repository evidence uses durable citations"
fi
echo

# --- Sensitive data guardrail ---
echo "${BLUE}-- sensitive data guardrail --${NC}"
sensitive_findings=0
sensitive_files_checked=0
sensitive_scan_errors=0
if ! command -v perl >/dev/null 2>&1; then
  echo "  ${RED}--${NC}  Perl is required for the sensitive-data scan"
  sensitive_scan_errors=1
else
  if ! scan_output=$(list_sensitive_files | scan_sensitive_files); then
    echo "  ${RED}--${NC}  cannot enumerate or scan all durable artifacts"
    sensitive_scan_errors=1
  fi
  while IFS=$'\t' read -r result detail; do
    case "$result" in
      checked) sensitive_files_checked=$((sensitive_files_checked + 1)) ;;
      finding)
        echo "  ${RED}--${NC}  $detail"
        sensitive_findings=$((sensitive_findings + 1))
        ;;
      error)
        echo "  ${RED}--${NC}  $detail"
        sensitive_scan_errors=$((sensitive_scan_errors + 1))
        ;;
    esac
  done <<< "$scan_output"
fi
if [ "$sensitive_scan_errors" -gt 0 ]; then
  echo "  ${RED}--${NC}  sensitive-data scan incomplete (${sensitive_files_checked} file(s) successfully scanned)"
elif [ "$sensitive_files_checked" -eq 0 ]; then
  echo "  ${GRAY}(no durable artifact files found)${NC}"
elif [ "$sensitive_findings" -eq 0 ]; then
  echo "  ${GREEN}OK${NC}  scanned $sensitive_files_checked durable artifact file(s); no sensitive-data patterns found"
else
  echo "  ${RED}--${NC}  $sensitive_findings sensitive-data pattern(s) found. Output is file:line:rule only; inspect locally and redact before commit."
fi
echo

# --- Project skills ---
echo "${BLUE}-- runtime project skills --${NC}"
project_skills_ok=0
project_skills_total=0
project_output_reference_total=0
project_skill_errors=0
if [ -d .agents/skills ]; then
  while IFS= read -r d; do
    [ -z "$d" ] && continue
    name=$(basename "$d")
    if is_output_reference_skill "$name"; then
      project_output_reference_total=$((project_output_reference_total + 1))
      echo "  ${GREEN}OK${NC}  $name  (listed as output/reference; excluded from default runtime guidance)"
      continue
    fi
    project_skills_total=$((project_skills_total + 1))
    if [ -f "$d/SKILL.md" ] && [ -r "$d/SKILL.md" ]; then
      lines=$(wc -l <"$d/SKILL.md" 2>/dev/null | tr -d ' ')
      echo "  ${GREEN}OK${NC}  $name  ($lines lines)"
      project_skills_ok=$((project_skills_ok + 1))
    else
      echo "  ${RED}--${NC}  $name  (missing or unreadable SKILL.md)"
      project_skill_errors=$((project_skill_errors + 1))
    fi
  done < <(find .agents/skills -mindepth 1 -maxdepth 1 -type d -name 'project-*' 2>/dev/null | sort)
  if [ "$project_skills_total" -eq 0 ] && [ "$project_output_reference_total" -eq 0 ]; then
    echo "  ${YELLOW}(no .agents/skills/project-*/ found)${NC}"
  elif [ "$project_skills_total" -eq 0 ]; then
    echo "  ${YELLOW}(no runtime input project-* skills found; only output/reference exceptions)${NC}"
  fi
else
  echo "  ${YELLOW}(.agents/skills/ does not exist)${NC}"
fi
if [ -f ./AGENTS.md ]; then
  if indexed_skills=$(list_indexed_skills); then
    while IFS= read -r skill_dir; do
      [ -z "$skill_dir" ] && continue
      if [ ! -f "$skill_dir/SKILL.md" ] || [ ! -r "$skill_dir/SKILL.md" ]; then
        echo "  ${RED}--${NC}  $skill_dir/SKILL.md  (indexed in AGENTS.md but missing or unreadable)"
        project_skill_errors=$((project_skill_errors + 1))
      fi
    done <<< "$indexed_skills"
  else
    echo "  ${RED}--${NC}  cannot read the AGENTS.md skill index"
    project_skill_errors=$((project_skill_errors + 1))
  fi
fi
echo

# --- Non-project skill directories ---
echo "${BLUE}-- non-project skill directories --${NC}"
non_project_skills_total=0
non_project_skills_unclassified=0
if [ -d .agents/skills ]; then
  while IFS= read -r d; do
    [ -z "$d" ] && continue
    non_project_skills_total=$((non_project_skills_total + 1))
    name=$(basename "$d")
    if is_output_reference_skill "$name"; then
      echo "  ${GREEN}OK${NC}  $name  (listed as output/reference; not auto-loaded as runtime SOW skill)"
    elif is_legacy_runtime_skill "$name"; then
      echo "  ${GREEN}OK${NC}  $name  (listed as legacy runtime skill; project-* alignment deferred)"
    elif [ -f "$d/SKILL.md" ]; then
      echo "  ${YELLOW}*${NC}  $name  (not auto-loaded as runtime SOW skill)"
      non_project_skills_unclassified=$((non_project_skills_unclassified + 1))
    else
      echo "  ${RED}--${NC}  $name  (not project-* and no SKILL.md)"
      non_project_skills_unclassified=$((non_project_skills_unclassified + 1))
    fi
  done < <(find .agents/skills -mindepth 1 -maxdepth 1 -type d ! -name 'project-*' 2>/dev/null | sort)
  if [ "$non_project_skills_total" -eq 0 ]; then
    echo "  ${GREEN}OK${NC}  none"
  elif [ "$non_project_skills_unclassified" -gt 0 ]; then
    echo "  ${GRAY}Classify each warning as output/reference, obsolete, or rename/wrap it as project-* if it is runtime input.${NC}"
  fi
else
  echo "  ${GRAY}(.agents/skills/ does not exist)${NC}"
fi
echo

# --- TODO files at project root ---
echo "${BLUE}-- TODO files at project root --${NC}"
todo_count=0
todo_tracked=false
while IFS= read -r f; do
  [ -z "$f" ] && continue
  todo_count=$((todo_count + 1))
  echo "  ${YELLOW}*${NC}  $f  (not yet migrated)"
done < <(find . -maxdepth 1 -name 'TODO-*.md' -o -maxdepth 1 -name 'TODO.md' 2>/dev/null | sort)
if [ "$todo_count" -gt 0 ]; then
  if grep -RiqE "root TODO|TODO file|TODO migration|TODO classification|orphan TODO" .agents/sow/pending .agents/sow/current 2>/dev/null; then
    todo_tracked=true
    echo "  ${GREEN}OK${NC}  root TODO classification/migration is tracked by a pending/current SOW"
  fi
else
  if [ -d .agents/sow/.todo-backup ]; then
    bk=$(find .agents/sow/.todo-backup -maxdepth 1 -name 'TODO*.md' 2>/dev/null | wc -l | tr -d ' ')
    if [ "$bk" -gt 0 ]; then
      echo "  ${GREEN}OK${NC}  no orphan TODO files (${bk} backed up at .agents/sow/.todo-backup/)"
    else
      echo "  ${GREEN}OK${NC}  no TODO files at project root"
    fi
  else
    echo "  ${GREEN}OK${NC}  no TODO files at project root"
  fi
fi
todo_untracked_count=$todo_count
if $todo_tracked; then
  todo_untracked_count=0
fi
echo

# --- Backup of pre-SOW AGENTS.md ---
echo "${BLUE}-- pre-SOW AGENTS.md backup --${NC}"
if [ -f ./AGENTS.md.pre-sow.bak ]; then
  echo "  ${GREEN}OK${NC}  AGENTS.md.pre-sow.bak present (preserves original)"
else
  if $initialized; then
    echo "  ${GRAY}(no backup file; either init was clean or backup name differs)${NC}"
  else
    echo "  ${GRAY}(not yet initialized)${NC}"
  fi
fi
echo

# --- Final verdict ---
echo "${BLUE}-- verdict --${NC}"
skill_classification_warnings=${non_project_skills_unclassified:-0}

sow_status_errors=$((sow_status_mismatch + sow_status_missing))
pre_impl_errors=$((sow_template_pre_impl_missing + current_sow_pre_impl_missing))
sensitive_gate_errors=$((sow_template_sensitive_gate_missing + current_sow_sensitive_gate_missing + sensitive_findings))
open_source_reference_errors=${sow_template_open_source_reference_missing:-0}
completion_rule_errors=${sow_template_completion_rule_missing:-0}
sow_evidence_errors=$((regression_order_violations + mirror_path_violations + open_source_reference_errors + completion_rule_errors))
framework_errors=$((framework_missing + project_skill_errors))

if [ "$sensitive_findings" -gt 0 ]; then
  echo "  ${RED}=== CRITICAL: sensitive data patterns found in durable artifacts. Redact before commit. ===${NC}"
  exit 2
fi
if [ "$sensitive_scan_errors" -gt 0 ] || ! $agents_list_complete; then
  echo "  ${RED}=== SOW audit incomplete. Resolve the checks reported above and rerun. ===${NC}"
  exit 1
fi

if $initialized && [ "$sections_missing" -eq 0 ] && [ "$sensitive_warning_missing" -eq 0 ] && [ "$agents_warning_missing" -eq 0 ] && [ "$bridge_missing" -eq 0 ] && [ "$sow_dir_missing" -eq 0 ] && [ "$empty_sow_dir_missing_keep" -eq 0 ] && [ "$framework_errors" -eq 0 ] && [ "$sow_status_errors" -eq 0 ] && [ "$pre_impl_errors" -eq 0 ] && [ "$sensitive_gate_errors" -eq 0 ] && [ "$sow_evidence_errors" -eq 0 ] && [ "$todo_untracked_count" -eq 0 ] && [ "$skill_classification_warnings" -eq 0 ]; then
  echo "  ${GREEN}=== SOW initialization complete and clean. ===${NC}"
  exit 0
elif $initialized && [ "$sections_missing" -eq 0 ] && [ "$sensitive_warning_missing" -eq 0 ] && [ "$agents_warning_missing" -eq 0 ] && [ "$bridge_missing" -eq 0 ] && [ "$sow_dir_missing" -eq 0 ] && [ "$empty_sow_dir_missing_keep" -eq 0 ] && [ "$framework_errors" -eq 0 ] && [ "$sow_status_errors" -eq 0 ] && [ "$pre_impl_errors" -eq 0 ] && [ "$sensitive_gate_errors" -eq 0 ] && [ "$sow_evidence_errors" -eq 0 ] && [ "$todo_untracked_count" -eq 0 ]; then
  echo "  ${YELLOW}=== SOW initialization structurally complete with skill classification warning(s):${NC}"
  echo "    ${YELLOW}- ${skill_classification_warnings} non-project skill director(y/ies) need classification in AGENTS.md${NC}"
  echo "    ${YELLOW}- Runtime input skills should be renamed/wrapped as .agents/skills/project-*/${NC}"
  echo "    ${YELLOW}- Output/reference skills should be listed separately and kept out of the generic runtime hook${NC}"
  exit 0
elif $initialized; then
  echo "  ${YELLOW}=== SOW marker present but partial state detected:${NC}"
  [ "$sections_missing" -gt 0 ] && echo "    ${YELLOW}- ${sections_missing} canonical AGENTS.md section(s) missing${NC}"
  [ "$sensitive_warning_missing" -gt 0 ] && echo "    ${YELLOW}- CRITICAL sensitive-data warning missing from AGENTS.md${NC}"
  [ "$agents_warning_missing" -gt 0 ] && echo "    ${YELLOW}- ${agents_warning_missing} AGENTS.md file(s) missing CRITICAL sensitive-data warning${NC}"
  [ "$bridge_missing" -gt 0 ] && echo "    ${YELLOW}- ${bridge_missing} cross-tool instruction bridge(s) missing${NC}"
  [ "$sow_dir_missing" -gt 0 ] && echo "    ${YELLOW}- ${sow_dir_missing} SOW directory(ies) missing${NC}"
  [ "$empty_sow_dir_missing_keep" -gt 0 ] && echo "    ${YELLOW}- ${empty_sow_dir_missing_keep} empty SOW directory(ies) missing .gitkeep/.keep${NC}"
  [ "$framework_missing" -gt 0 ] && echo "    ${YELLOW}- ${framework_missing} project-local framework file(s) missing${NC}"
  [ "$project_skill_errors" -gt 0 ] && echo "    ${YELLOW}- required project skill check(s) failed${NC}"
  [ "$sow_status_mismatch" -gt 0 ] && echo "    ${YELLOW}- ${sow_status_mismatch} SOW status/directory mismatch(es)${NC}"
  [ "$sow_status_missing" -gt 0 ] && echo "    ${YELLOW}- ${sow_status_missing} SOW file(s) missing Status line${NC}"
  [ "$sow_template_pre_impl_missing" -gt 0 ] && echo "    ${YELLOW}- project-local SOW template missing Pre-Implementation Gate${NC}"
  [ "$current_sow_pre_impl_missing" -gt 0 ] && echo "    ${YELLOW}- ${current_sow_pre_impl_missing} current SOW(s) missing Pre-Implementation Gate${NC}"
  [ "$sow_template_sensitive_gate_missing" -gt 0 ] && echo "    ${YELLOW}- project-local SOW template missing sensitive data gates${NC}"
  [ "$current_sow_sensitive_gate_missing" -gt 0 ] && echo "    ${YELLOW}- ${current_sow_sensitive_gate_missing} current SOW(s) missing sensitive data handling/gate${NC}"
  [ "$sensitive_findings" -gt 0 ] && echo "    ${YELLOW}- ${sensitive_findings} sensitive-data finding(s) in durable artifacts${NC}"
  [ "${sow_template_open_source_reference_missing:-0}" -gt 0 ] && echo "    ${YELLOW}- project-local SOW template missing open-source reference evidence field${NC}"
  [ "${sow_template_completion_rule_missing:-0}" -gt 0 ] && echo "    ${YELLOW}- project-local SOW template missing completed-status or one-commit close rule${NC}"
  [ "$regression_order_violations" -gt 0 ] && echo "    ${YELLOW}- ${regression_order_violations} SOW file(s) have regression sections before original outcome/lessons/follow-up${NC}"
  [ "$mirror_path_violations" -gt 0 ] && echo "    ${YELLOW}- ${mirror_path_violations} SOW file(s) use local mirror absolute paths instead of owner/repo @ commit citations${NC}"
  [ "$todo_untracked_count" -gt 0 ] && echo "    ${YELLOW}- ${todo_untracked_count} untracked orphan TODO file(s) at project root${NC}"
  [ "$skill_classification_warnings" -gt 0 ] && echo "    ${YELLOW}- ${skill_classification_warnings} non-project skill director(y/ies) need classification${NC}"
  echo "  ${YELLOW}    Repair non-destructively using the project-local AGENTS.md and .agents/sow/SOW.template.md.${NC}"
  exit 1
else
  echo "  ${YELLOW}=== SOW NOT initialized. Install a project-local SOW framework before using SOWs here. ===${NC}"
  if [ ! -f ./AGENTS.md ]; then
    echo "  ${YELLOW}    AGENTS.md missing; create or normalize project instructions first.${NC}"
  fi
  exit 0
fi
