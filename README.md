# Switchboard Approvals

A small [Claude Code](https://docs.claude.com/en/docs/claude-code) plugin that lets the
Switchboard iPhone app answer Claude Code's permission prompts ("Claude wants to run this
command: allow?"). This repository holds exactly the files the app installs, so you can read
them before you add the plugin.

## What it does

The plugin adds one `PermissionRequest` hook. When Claude Code asks for permission, the hook:

1. writes the request (the JSON Claude Code passes to hooks: the tool, the command, the folder)
   to a private folder in your home folder,
2. waits up to about 110 seconds for an answer file that Switchboard writes over your own SSH
   connection,
3. passes "allow" or "deny" back to Claude Code, or nothing at all.

Claude Code's own prompt stays up in the terminal the whole time. **If no answer comes**
(Switchboard isn't connected, you don't answer, the hook is stopped), the hook gives no
decision and Claude Code's own prompt decides, as if the plugin weren't there.

The hook uses no network. It only passes a prompt and your answer through files that
Switchboard reads and writes over the SSH connection you opened. There is no "always allow":
each answer is for one request.

The answer files are protected the way the rest of your account is: any program running as your
own user on that host could also write one. So the plugin is as safe as your account on that
host, no more.

## Files and folders

| Path | What |
| --- | --- |
| `.claude-plugin/marketplace.json` | A one-plugin marketplace named `switchboard` |
| `switchboard-approvals/.claude-plugin/plugin.json` | The plugin's name and version |
| `switchboard-approvals/hooks/hooks.json` | The `PermissionRequest` hook, 120 s timeout |
| `switchboard-approvals/hooks/permission-request.sh` | The hook (plain `sh`) |

On the host, installing creates:

- `~/.switchboard/claude-plugin/`: these files (when Switchboard adds the plugin)
- `~/.switchboard/claude/req/` and `~/.switchboard/claude/ans/`: the request and answer
  files, folders `0700`, files `0600`. Each request is removed when its hook finishes; files
  left by a hook that was killed stay until Switchboard sees their hook is gone.
- Claude Code's own records: the plugin in `~/.claude/settings.json` (`enabledPlugins`) and
  under `~/.claude/plugins/`. Your other Claude Code settings stay as they are.

## Install by hand

Switchboard adds the plugin for you (Agents › Set Up). To do it yourself instead:

```sh
claude plugin marketplace add ChrisSewell/switchboard-approvals
claude plugin install switchboard-approvals@switchboard
```

Switchboard sees a copy installed this way and won't add a second one. Claude Code sessions
already running need a restart to pick the hook up.

## Remove

```sh
claude plugin uninstall switchboard-approvals@switchboard
claude plugin marketplace remove switchboard
rm -r ~/.switchboard/claude-plugin ~/.switchboard/claude
```

(Switchboard's Settings › Agents › Remove does the same.) Running sessions keep the hook
until they restart.

## Versions

Each app version installs one tagged version of these files, byte for byte. Tags are never
moved.

| Tag | Used by | Changes |
| --- | --- | --- |
| [v1.0.0](https://github.com/ChrisSewell/switchboard-approvals/tree/v1.0.0) | Switchboard 0.16.0 and 0.17.0 | The first version. |

## License

MIT, see [LICENSE](LICENSE).

Not affiliated with or endorsed by Anthropic. Claude Code is Anthropic's product.
