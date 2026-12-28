# tasks

One file per scheduled task: the trigger, the repos it mounts, the exact settings to enter, and a prompt that only holds the preflight line (see [Cost](#cost)) and says which skill to run. Procedure belongs in `kit/**/SKILL.md`, not here. See `docs/architecture.md` §4.

## Cost

Every run is paid by the Claude subscription and nothing else (ADR-027). Claude Code's rules on credits change; this section was checked on 2026-12-28 against [scheduled tasks](https://code.claude.com/docs/en/routines), [models](https://code.claude.com/docs/en/model-config) and [authentication](https://code.claude.com/docs/en/authentication).

- **Keep usage credits off**: [claude.ai/settings/usage](https://claude.ai/settings/usage). On Team and Enterprise an admin does it at [claude.ai/admin-settings/usage](https://claude.ai/admin-settings/usage). With credits off, a run over the limit is rejected until the usage window resets. With credits on, it continues at a metered price.
- **Choose the model named in the task's file**: Opus, Sonnet or Haiku. Do not choose a model marked "Requires usage credits" (Fable, on some plans), Sonnet 4.6 with 1M context (`[1m]`), Opus 4.6 with 1M context on Pro, or fast mode.
- **Keep Anthropic keys out of cloud environments, repos and GitHub secrets.** Cloud sessions ignore `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN` and `apiKeyHelper`, but the CLI, the Agent SDK and GitHub Actions use them before the subscription. The preflight line in each prompt stops a run that finds one of the two variables, and `scripts/segoy doctor <checkout>` finds all three in a repo's settings and workflows.

A changed prompt here does not change a task that exists already: paste it into the task again.
