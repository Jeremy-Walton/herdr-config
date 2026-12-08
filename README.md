# Herdr.app config

My setup for running several coding agents at once in the [Herdr](https://herdr.dev) desktop app on macOS, each on its own branch.

Based on Gavin O'Melia's [herdr-config](https://github.com/gavinomelia/herdr-config), which does the same for the herdr TUI on Linux.

- `herdr-app/layouts/islands.json` and `herdr-app/mods/islands-*`: my Herdr layout. Its status bar links to the portless servers running in the shown space and to the open PR for its branch.
- `herdr-app/themes/cobalt2.json`: the dark theme I use with it.
- `herdr-app/settings.json` and `herdr-app/sounds/silent.mp3`: my Herdr settings. The blocked-agent sound is silenced because a hook already plays one.
- `herdr-app/wt/`: the scripts that make [wt](https://github.com/gavinomelia/wt) open each worktree as a Herdr space, plus the Herdr-only commands `wt key`, `wt scratch`, `wt layout`, and `wt review`.
- `herdr-app/keys.wt.json`: the Herdr key bindings for wt, to merge into `~/.config/herdr-app/keys.json`.

## Worktrees with wt

[wt](https://github.com/gavinomelia/wt) gives every branch its own git worktree. It's its own tool and knows nothing about Herdr. The scripts in `herdr-app/wt/` connect the two. They started as wt's [herdr-app example](https://github.com/gavinomelia/wt/tree/main/examples/herdr-app), and they live here because they belong to Herdr, not to wt.

`wt new` (cmd+shift+t) asks for a branch, a Linear issue (`ABC-1234`), or a PR (`pr:1234`). It then opens a space with:

1. a **code** tab: the agent (Claude, or Codex with cmd+alt+t) on the left, a shell on the right, and `$WT_EDITOR_COMMAND` under the agent if it's set;
2. a **server** tab that runs `wt serve`, when the project sets `WT_SERVE`.

For a Linear issue the agent starts by reading the issue, and for a PR, by reading the PR. A branch that already has a space gets it shown. A worktree whose space was closed gets a new one, in which Claude continues its last conversation.

| Key | Runs | What it does |
|---|---|---|
| cmd+shift+t | `wt new` | New worktree space (cmd+alt+t uses Codex) |
| cmd+shift+s | `wt scratch` | A space on the main checkout with no branch, for questions |
| cmd+shift+o | `wt open` | Opens this checkout's URL in the browser |
| cmd+shift+r | `wt review` | A read-only Codex review of this branch beside the focused pane |
| cmd+alt+w | `wt ls` | Every worktree with its PR, CI, and changes |
| cmd+alt+shift+w | `wt prune` | Removes worktrees whose PR merged, and asks about abandoned ones |

The keys run `wt` in the focused terminal's folder, so they act on the project that terminal is in.

How an app gets its own databases and URL per branch is project setup, not Herdr. `wt/rails-postgres/` holds my copy of wt's [rails-postgres](https://github.com/gavinomelia/wt/tree/main/examples/rails-postgres) example, with per-project settings in `~/.config/wt/projects/<repo>.env`. It differs from the example in these ways:

- For an app on dotenv, `wt setup` copies the main checkout's `.env`, `.env.local`, `.env.development.local`, and `.env.test.local` into the worktree on every run, then adds the worktree's database names. Lines a worktree adds below its `# wt: this worktree` marker are kept. An app that builds its links from one setting names it in `WT_URL_VAR`, and setup sets it to the worktree's portless URL. Apps that load a `.env_overrides.rb` still get one. Set `WT_ENV_STYLE=dotenv` or `overrides` in the project settings to choose.
- `clone_files` ignores the exit code macOS `cp -n` returns when it skips an existing file.
- `wt serve` runs the project's own Procfile (`WT_PROCFILE`, default `Procfile.dev`). With `WT_APP` set, a `web:` line not already under portless becomes `portless run --name $WT_APP $WT_WEB` (`WT_WEB` defaults to `bin/rails server`).
- The auto-login initializer signs in the Devise model named in `WT_AUTO_LOGIN_MODEL`, so it names no app's model.

Everything about one app lives in its `~/.config/wt/projects/<repo>.env`, not in these scripts.

## Install

```sh
git clone https://github.com/Jeremy-Walton/herdr-config ~/Workspace/herdr-config
cp -R ~/Workspace/herdr-config/herdr-app/layouts ~/Workspace/herdr-config/herdr-app/mods ~/Workspace/herdr-config/herdr-app/themes ~/Workspace/herdr-config/herdr-app/sounds ~/Workspace/herdr-config/herdr-app/wt ~/Workspace/herdr-config/herdr-app/settings.json ~/.config/herdr-app/
mkdir -p ~/.config/wt && cp -R ~/Workspace/herdr-config/wt/rails-postgres ~/.config/wt/
herdr-app do layout.switch --name islands
herdr-app do app.theme --name cobalt2
```

These are copies, so after changing the layout or the scripts in `~/.config/herdr-app` or `~/.config/wt/rails-postgres`, copy them back here before committing.

For the worktree keys, install wt, and merge `herdr-app/keys.wt.json` into `~/.config/herdr-app/keys.json`:

```sh
npm install -g @gavinomelia/wt
```

With nodenv, a global package exists only for the Node version that installed it. Install wt again after you change your global Node version, and in any project that pins another one.

Then point wt at the Herdr scripts in `~/.config/wt/config`. `WT_MAIN` stays unset, so the keys act on the focused terminal's project:

```sh
H="$HOME/.config/herdr-app/wt"
WT_ON_OPEN="$H/on-open"
WT_ON_REMOVE="$H/on-remove"
WT_COMMANDS="$HOME/.config/wt/commands:$H"
WT_AGENT=claude
```

Last, run `wt init` in each project's main checkout to set up its databases and server. It sees `WT_ON_OPEN` already set and leaves the Herdr part alone.

To upgrade wt, run `npm update -g @gavinomelia/wt`. Upgrades never touch your Herdr scripts or `~/.config/wt`.
