# OpenCode in Rex

OpenCode V2 configuration: Codex plans, DeepSeek implements and verifies.

## Use

Run `opencode` from a project in Rex, then:

1. `/design <task>` selects Plan and `openai/gpt-6.2-sol#high`.
2. Read the plan and resolve any questions.
3. `/implement` approves the latest plan and selects Build with
   `opencode-go/deepseek-v4-pro` in the same conversation.
4. Continue execution with DeepSeek. Use `/design` again for a new planning phase.

Use the commands rather than just switching agents: V2 stores the session model
separately, and an agent selection alone need not change it. The commands explicitly
set both agent and model. Existing sessions and project config can override defaults;
check the displayed model when resuming older work.

| Work | Model |
| --- | --- |
| Planning | GPT-6.2 Sol, high reasoning, ChatGPT subscription |
| Build and general implementation workers | DeepSeek V4 Pro, OpenCode Go |
| Read-only exploration | DeepSeek V4.1 Flash, OpenCode Go |
| Compaction | DeepSeek V4 Pro |
| Titles and brief summaries | DeepSeek V4.1 Flash |

Plan cannot use edit tools or launch implementation workers. Shell actions require
approval. Explore has no shell, edit, or delegation permission. These are tool
permissions, not an operating-system sandbox. Built-in agent prompts are retained.

## Connect accounts

- `opencode auth login openai`: choose ChatGPT sign-in, not an API key.
- `opencode auth login opencode-go --method key`: enter your Go API key directly
  into the terminal. In 2.4.4 the separate `opencode` browser login exposes Console
  models and does not connect the configured `opencode-go` provider.
- `opencode auth list`: check connected accounts.
- `opencode models`: verify the exact configured models are available.
- `opencode mcp auth posthog`: reconnect the retained PostHog server.

If DeepSeek is unavailable, check the OpenCode Console privacy setting for Global
regions and your Go allowance. Do not silently substitute a paid API route or
another model. Credentials belong in OpenCode's local storage, never this repo.

## Code Mode

V2's built-in `execute` tool batches calls and filters intermediate results.
PostHog explicitly uses `codemode: true`. No third-party Code Mode plugin is needed.
Automatic compaction and normal context limits remain enabled. Token savings are
workload-dependent; no savings percentage has been measured for this setup.

## Installation and ownership

Installed with `brew install anomalyco/tap/opencode-v2` (2.4.4 at setup).
The V1 formula remains installed but unlinked.

The active `~/.config/opencode/opencode.json` and `skills` are symlinks to this
directory. Only portable configuration and skills are tracked. The retained skills
are `open-pr` and a Git-only `rebase`; neither needs a terminal integration.
Workmux/Herdr plugins and Workmux-dependent skills are absent from the active setup.
Those skill IDs are also denied in OpenCode so compatibility discovery from shared
skill folders cannot reintroduce them. Other applications and dotfiles were not changed.

## Verify

Run `opencode debug config`, `opencode debug agents`, `opencode auth list`, and
`opencode mcp list`. In a disposable project, use `/design` for a tiny change, then
`/implement`; check the actual model on each response and a subsequent ordinary
follow-up. Verify tests pass and a delegated exploration response uses Flash.
Exercise Code Mode with independent read-only calls and verify denied edit/shell
operations remain denied for Explore.

Setup checks completed: official V2 JSON Schema validation, runtime configuration
loading, resolved agent models, and removal of obsolete integration references.
Authenticated GPT-6.2 Sol planning and `/design` smoke tests passed: the command
selected Plan with the high reasoning variant, read two fixture files, and proposed
the fix without changing them. Both retained skills load through the V2 API.
Code Mode successfully ran two model-catalog queries in parallel and returned only
provider names and counts. Local file reads remain native tools in this release;
Code Mode is not a wrapper around every built-in tool.
DeepSeek execution, handoff persistence, PostHog calls, and token measurements are
not yet verified. Go key entry was deferred by the user; PostHog needs OAuth.

## Roll back

The complete previous config, including dependencies and plugins, is preserved at:

`~/.config/opencode-v1-backup-20261203-152028`

Stop V2 with `opencode service stop` and close its clients. Move the current
`~/.config/opencode` directory aside, then move the backup to that original path.
Run `brew unlink opencode-v2` and `brew link opencode`. This restores the original
1.19.6 configuration and executable; leave V2 data alone so it is preserved too.
Never run V1 against the active V2-only configuration.

## References

- [V2 installation](https://opencode.ai/docs/)
- [Migration](https://opencode.ai/docs/migrate-v1/)
- [Command model selection](https://opencode.ai/docs/commands/#execution)
- [Code Mode](https://opencode.ai/docs/tools/#execute)
- [Configuration inspiration](https://github.com/yamirghofran/dotfiles/tree/main/.config/opencode)
