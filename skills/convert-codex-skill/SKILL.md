---
name: convert-codex-skill
description: Convert an OpenAI Codex CLI skill repository into a Claude Code skill and install it locally. Use this skill whenever the user provides a GitHub URL for a Codex skill, mentions "codex skill", "convert skill", "import skill from GitHub", or wants to install a skill from a repository that uses openai.yaml or ~/.codex/skills/ conventions. Also trigger when the user pastes any GitHub URL and asks if it works with Claude Code — check if it's a Codex skill and convert it automatically if so. Trigger for batch requests like "install all these skills" with multiple URLs too.
---

# Convert Codex Skill to Claude Code

This skill converts an OpenAI Codex CLI skill repository into a Claude Code-compatible skill and installs it to `~/.claude/skills/`.

Codex CLI skills and Claude Code skills share the same idea — Markdown instructions + bundled scripts — but differ in:
- **Install path**: Codex uses `~/.codex/skills/`, Claude Code uses `~/.claude/skills/`
- **Agent definition**: Codex uses `agents/openai.yaml`, Claude Code uses SKILL.md frontmatter
- **Trigger description**: Codex uses `default_prompt` in YAML, Claude Code uses the `description` frontmatter field

## Flags

The user may request these modes — detect them from context or explicit request:

- **`--dry-run`** (or "preview", "show me what would change"): Show the converted SKILL.md and file list without writing anything to disk
- **`--batch`** (or multiple URLs): Convert and install multiple skills in sequence

## Workflow

### 1. Handle multiple URLs (batch mode)

If the user provides more than one GitHub URL, process each one sequentially. Report a summary table at the end showing success/failure per skill.

### 2. Inspect the repository

Fetch the file tree:
```bash
curl -s "https://api.github.com/repos/<owner>/<repo>/git/trees/main?recursive=1" \
  | python3 -c "import sys,json; [print(f['path']) for f in json.load(sys.stdin)['tree']]"
```

If that returns an error (private repo, wrong branch, etc.), try `master` instead of `main`. If still unavailable, tell the user to clone the repo locally.

Look for:
- `skills/<skill-name>/SKILL.md`
- `skills/<skill-name>/agents/openai.yaml`
- `skills/<skill-name>/scripts/`

If the repo doesn't have `openai.yaml` and no `SKILL.md`, it's not a Codex skill — tell the user what you found and stop.

### 3. Determine the skill name

Use the directory name inside `skills/` (e.g., `game-bgm-video-maker`). Fall back to the repository name if there's no `skills/` subdirectory.

### 4. Fetch source files

```bash
curl -fsSL "https://raw.githubusercontent.com/<owner>/<repo>/main/skills/<name>/SKILL.md"
curl -fsSL "https://raw.githubusercontent.com/<owner>/<repo>/main/skills/<name>/agents/openai.yaml"
```

### 5. Build the converted SKILL.md

Combine `SKILL.md` body and `openai.yaml` metadata:

**Frontmatter:**
```yaml
---
name: <skill-name>
description: <short_description from openai.yaml, expanded with use cases from default_prompt and SKILL.md body>
---
```

The `description` field is the primary trigger mechanism in Claude Code — make it specific and slightly "pushy" about when to invoke the skill.

**Body:** Use the existing SKILL.md content with only these changes:
- Replace "Codex" → "Claude Code" where it refers to the tool itself
- Update `~/.codex/` → `~/.claude/`
- Keep all workflow steps, script references, and domain logic exactly as-is

### 6. Generate a diff report

Before installing, always show a summary of changes made:

```
=== Conversion Report: <skill-name> ===
✅ Added frontmatter (name, description)
✅ Updated install path: ~/.codex/ → ~/.claude/
✅ Renamed tool reference: Codex → Claude Code (3 occurrences)
⚠️  WARNING: openai.yaml contained 'model: gpt-4o' — model references are Codex-specific and were removed
⚠️  WARNING: Script 'call_agent.py' references OpenAI API — may not work without modification
📦 Scripts to download: detect_fixed_segments.py, render_title_png.py, ...
```

Warnings to flag:
- Any `model:` field referencing OpenAI models (GPT-4, gpt-4o, etc.)
- Scripts that import `openai` or reference OpenAI API
- References to `~/.codex/` that couldn't be auto-updated
- Any `agents/` config beyond `openai.yaml` (multi-agent Codex features have no Claude Code equivalent)

### 7. Dry-run mode

If the user asked for dry-run / preview, stop here. Display the full converted SKILL.md and the list of scripts that would be downloaded. Do not write any files.

### 8. Check for existing installation + backup

```bash
ls ~/.claude/skills/<skill-name>.md 2>/dev/null
```

If the file exists:
- Back it up automatically: `cp ~/.claude/skills/<skill-name>.md ~/.claude/skills/<skill-name>.md.bak`
- Tell the user: "Backed up existing skill to `<skill-name>.md.bak` and overwriting."
- Do NOT ask for confirmation unless the user previously said "don't overwrite" — default is to proceed.

### 9. Download scripts verbatim

**Always download scripts with curl — never reconstruct or summarize them:**

```bash
mkdir -p ~/.claude/skills/<skill-name>-scripts
curl -fsSL "https://raw.githubusercontent.com/<owner>/<repo>/main/skills/<name>/scripts/<filename>" \
  -o ~/.claude/skills/<skill-name>-scripts/<filename>
```

Log `✅ <filename>` or `❌ <filename> (failed)` for each. If a script fails, warn but continue.

### 10. Detect dependencies

Scan the downloaded SKILL.md and scripts for dependency hints:

- Python packages: lines matching `pip install` or `import <pkg>` for non-stdlib packages
- System tools: `brew install`, `xcode-select`, `ffmpeg`, `swift`, etc.
- Platform restrictions: `AVFoundation`, `AppKit`, `darwin` → macOS only

Report a **Dependencies** section in the final summary:
```
📋 Dependencies detected:
   pip install opencv-python numpy Pillow
   xcode-select --install  (Swift scripts require macOS + Xcode CLI)
⚠️  Platform: macOS only (AVFoundation detected)
```

### 11. Install

```bash
mkdir -p ~/.claude/skills
```

Write the converted SKILL.md to `~/.claude/skills/<skill-name>.md`.

### 12. Final summary

```
✅ Installed: ~/.claude/skills/<skill-name>.md
📁 Scripts:   ~/.claude/skills/<skill-name>-scripts/ (6 files)
🔑 Trigger:   /<skill-name>
📋 Dependencies: pip install opencv-python numpy Pillow
⚠️  1 warning — see Conversion Report above
```

For batch mode, append a table:
```
| Skill            | Status    | Warnings |
|------------------|-----------|----------|
| game-bgm-maker   | ✅ Done   | 0        |
| other-skill      | ✅ Done   | 2        |
```

## Edge Cases

- **No `scripts/` folder**: Install SKILL.md only. Note the skill may reference scripts needing manual creation.
- **Private repo**: Tell the user to clone locally and provide the local path.
- **Non-Codex repo**: Describe what you found and explain why it can't be auto-converted.
- **No SKILL.md, only openai.yaml**: Reconstruct a minimal body from `default_prompt` and README; note the reconstruction.
- **`master` vs `main` branch**: Try both before giving up.
