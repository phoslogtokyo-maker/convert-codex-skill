# convert-codex-skill

A Claude Code skill that converts [OpenAI Codex CLI](https://github.com/openai/codex) skills into Claude Code skills and installs them locally.

## What it does

Paste a Codex skill's GitHub URL into Claude Code and this skill will:

1. Fetch the repository and detect Codex skill structure
2. Convert `SKILL.md` + `agents/openai.yaml` → Claude Code format (with proper frontmatter)
3. Show a **diff report** of every change made, with warnings for Codex-specific items that couldn't be translated
4. Support **dry-run mode** — preview the conversion without writing any files
5. **Back up** any existing skill before overwriting (`<name>.md.bak`)
6. Download all bundled scripts verbatim via `curl`
7. Detect and report **dependencies** (pip packages, system tools, platform requirements)
8. Support **batch installs** — convert multiple skills at once

## Requirements

- [Claude Code](https://claude.ai/code)
- macOS / Linux
- `curl` and `python3` (both available by default on macOS)

## Installation

```bash
git clone https://github.com/<your-username>/convert-codex-skill.git
cd convert-codex-skill
./install.sh
```

Or install manually:

```bash
cp skills/convert-codex-skill/SKILL.md ~/.claude/skills/convert-codex-skill.md
```

## Usage

In any Claude Code session:

```
/convert-codex-skill
```

Or just paste a Codex skill URL and ask:

```
https://github.com/someone/some-codex-skill  Claude Codeで使える？
```

```
これらのスキルをまとめてインストールして:
https://github.com/user/skill-a
https://github.com/user/skill-b
```

### Dry-run (preview without installing)

```
https://github.com/someone/some-codex-skill  dry-runで変換内容を見せて
```

## Example output

```
=== Conversion Report: game-bgm-video-maker ===
✅ Added frontmatter (name, description)
✅ Updated install path: ~/.codex/ → ~/.claude/
✅ Renamed tool reference: Codex → Claude Code (2 occurrences)
📦 Scripts to download: detect_fixed_segments.py, render_title_png.py, ...

📋 Dependencies detected:
   pip install opencv-python numpy Pillow
   xcode-select --install  (Swift scripts require macOS + Xcode CLI)
⚠️  Platform: macOS only (AVFoundation detected)

✅ Installed: ~/.claude/skills/game-bgm-video-maker.md
📁 Scripts:   ~/.claude/skills/game-bgm-video-maker-scripts/ (6 files)
🔑 Trigger:   /game-bgm-video-maker
```

## What's NOT converted (and why)

Some Codex features have no Claude Code equivalent:

| Codex feature | Status |
|---|---|
| `model: gpt-4o` in openai.yaml | ⚠️ Removed with warning |
| Scripts importing `openai` Python SDK | ⚠️ Warning shown, script kept as-is |
| Multi-agent configs beyond openai.yaml | ⚠️ Warning shown |
| `~/.codex/` path references | ✅ Auto-updated to `~/.claude/` |

## What's intentionally NOT included

- **Version tracking / update-check**: Would require persistent state outside of Claude Code
- **Post-install test runner**: Skills require a separate session to invoke; automated testing isn't meaningful here

## License

MIT
