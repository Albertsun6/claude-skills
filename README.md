# claude-skills

A collection of [Claude Code](https://claude.com/claude-code) skills published openly.

> 中文友好：每个 skill 的 `SKILL.md` 以及内部 prompts / phases 都是中英混合，主要语言为中文。

## Skills

| Skill | What it does | Docs |
|---|---|---|
| [`survey`](survey/) | Researches any topic with a 6-phase pipeline: brief → **parallel heterogeneous search** (2 Claude agents + 1 GPT-5.5 via `cursor-agent`) → synthesis → audio narration → citation health check → multi-round debate with human arbitration on unresolved disagreements. Designed to fight Claude training-data blindspots. | [survey/SKILL.md](survey/SKILL.md) |

More skills will be added here over time.

## Install

### Option A — clone + symlink (recommended; gets `git pull` updates)

```bash
git clone https://github.com/Albertsun6/claude-skills.git ~/code/claude-skills
ln -s ~/code/claude-skills/survey ${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/survey
```

To update later:

```bash
cd ~/code/claude-skills && git pull
```

### Option B — copy (one-shot, no updates)

```bash
git clone https://github.com/Albertsun6/claude-skills.git /tmp/claude-skills
cp -R /tmp/claude-skills/survey ${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/survey
```

Then restart Claude Code (or open a new session) so it picks up the new skill.

## Requirements

### `survey`

- **Claude Code** — required (this is a Claude Code skill).
- **`cursor-agent` CLI** — *optional*. If present, Phase 2 (research) runs heterogeneous search across 2 Claude agents + 1 GPT-5.5-medium (Cursor), and Phase 6 (debate) is cross-model. If absent, the skill auto-downgrades to 3 Claude agents and shows a banner — quality drops but the skill still runs.
- **`OPENAI_API_KEY`** — *optional*. Without it, the audio narration step (Phase 5) is macOS-only via `say`. With it, audio works cross-platform via OpenAI TTS.
- **macOS** for default audio (`say`). Other OSes need `OPENAI_API_KEY`.

## Usage

In a Claude Code session, the skill is auto-discovered. Trigger it by:

- Saying things like *"调研一下 X"*, *"了解一下别人怎么做 Y"*, *"benchmark Z"*, *"X 的最佳实践"*
- Or typing `/survey <topic>`

The skill enforces every phase as a quality gate — there are no skip flags by design. Each run produces a structured report, audio narration, citation audit, and debate transcript.

## Contributing

Issues and PRs welcome. If you build a new skill on top of this scaffold or want to suggest improvements to `survey`, open an issue first to discuss.

## License

[MIT](LICENSE) © 2026 Albert
