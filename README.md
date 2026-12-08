# Herdr.app config

My setup for running several coding agents at once in the [Herdr](https://herdr.dev) desktop app on macOS, each on its own branch.

Based on Gavin O'Melia's [herdr-config](https://github.com/gavinomelia/herdr-config), which does the same for the herdr TUI on Linux.

- `herdr-app/layouts/islands.json` and `herdr-app/mods/islands-*`: my Herdr layout. Its status bar links to the portless servers running in the shown space and to the open PR for its branch.
- `herdr-app/themes/cobalt2.json`: the dark theme I use with it.
- `herdr-app/settings.json` and `herdr-app/sounds/silent.mp3`: my Herdr settings. The blocked-agent sound is silenced because a hook already plays one.
- `herdr-app/wt/`: the scripts that make [wt](https://github.com/gavinomelia/wt) open each worktree as a Herdr space, plus the Herdr-only commands `wt key`, `wt scratch`, `wt layout`, and `wt review`.
- `herdr-app/keys.wt.json`: the Herdr key bindings for wt, to merge into `~/.config/herdr-app/keys.json`.
- `wt/`: my wt scripts for Rails apps on PostgreSQL, the Linear branch lookup, and a template for an app's wt settings.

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

## Per-app setup

How an app gets its own databases and URL per branch is project setup, not Herdr. `wt/rails-postgres/` holds my copy of wt's [rails-postgres](https://github.com/gavinomelia/wt/tree/main/examples/rails-postgres) scripts, and each app's settings live in `~/.config/wt/projects/<main checkout folder>.env`. The scripts name no app; everything about one app lives in its settings file.

For each worktree, `wt setup`:

- clones the main checkout's dev database, or its `wt snapshot`, into `<prefix>_<branch>`, and creates `<prefix>_test_<branch>` and the parallel test databases;
- for an app on dotenv, copies the main checkout's `.env`, `.env.local`, `.env.development.local`, and `.env.test.local` on every run, then sets `DATABASE_NAME`, `DATABASE_TEST_NAME`, and `ADDITIONAL_HOST` below a `# wt: this worktree` marker. Lines a worktree adds below the marker are kept. An app that loads a `.env_overrides.rb` gets one instead; `WT_ENV_STYLE=dotenv` or `overrides` picks one;
- links the credentials keys, copies `node_modules` and built assets, and runs `bundle install`, `yarn install`, and the migrations;
- with `WT_AUTO_LOGIN_EMAIL` and `WT_AUTO_LOGIN_MODEL` set, adds an untracked initializer that signs the browser in as that Devise record.

`wt serve` runs the app's own `bin/portless`. There's no shared serve script or Procfile.

An app needs:

- `config/database.yml` reading `DATABASE_NAME` and `DATABASE_TEST_NAME`, and `config.hosts` allowing `ADDITIONAL_HOST`. Rails' default `.localhost` host allows one subdomain level, and `<branch>.<app>.localhost` is two;
- a `bin/portless` that starts the portless proxy and runs its dev processes under `portless run --name <WT_APP>`, setting any URL the app builds links from.

These scripts differ from wt's example: they copy dotenv files, take the auto-login model from `WT_AUTO_LOGIN_MODEL`, leave serving to the app, and `clone_files` ignores the exit code macOS `cp -n` returns when it skips an existing file.

## Install

```sh
git clone https://github.com/Jeremy-Walton/herdr-config ~/Workspace/herdr-config
cp -R ~/Workspace/herdr-config/herdr-app/layouts ~/Workspace/herdr-config/herdr-app/mods ~/Workspace/herdr-config/herdr-app/themes ~/Workspace/herdr-config/herdr-app/sounds ~/Workspace/herdr-config/herdr-app/wt ~/Workspace/herdr-config/herdr-app/settings.json ~/.config/herdr-app/
mkdir -p ~/.config/wt/projects && cp -R ~/Workspace/herdr-config/wt/rails-postgres ~/Workspace/herdr-config/wt/linear ~/.config/wt/
herdr-app do layout.switch --name islands
herdr-app do app.theme --name cobalt2
```

These are copies, so after changing the layout or the scripts in `~/.config/herdr-app` or `~/.config/wt`, copy them back here before committing.

Install wt and portless, and merge `herdr-app/keys.wt.json` into `~/.config/herdr-app/keys.json`:

```sh
npm install -g @gavinomelia/wt portless
```

With nodenv, a global package exists only for the Node version that installed it. Install them again after you change your global Node version, and in any project that pins another one.

Point wt at the Herdr scripts in `~/.config/wt/config`. `WT_MAIN` stays unset, so the keys act on the focused terminal's project:

```sh
H="$HOME/.config/herdr-app/wt"
WT_ON_OPEN="$H/on-open"
WT_ON_REMOVE="$H/on-remove"
WT_COMMANDS="$HOME/.config/wt/commands:$H"
WT_AGENT=claude
```

For each app, copy `wt/projects/rails-postgres.env.example` to `~/.config/wt/projects/<main checkout folder>.env` and fill it in. Don't run `wt init` for these apps: it writes a serve script and Procfile these scripts no longer use. Then, with the main checkout's server stopped, run `wt snapshot` once in the main checkout, so new worktrees can clone the database while it runs.

`wt new ABC-1234` asks Linear for the issue's branch through `wt/linear/ticket-branch`, which runs a headless Claude Code with your Linear connector and needs `jq`.

To upgrade wt, run `npm update -g @gavinomelia/wt`. Upgrades never touch your Herdr scripts or `~/.config/wt`.
