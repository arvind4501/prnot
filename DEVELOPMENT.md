# Development

## Prerequisites

- Ruby 3.2+
- Linux with `notify-send` (libnotify) for desktop notification testing

## Setup

```bash
git clone https://github.com/ajangir/prnot.git
cd prnot
bundle install
```

## Running locally

```bash
bundle exec ./bin/prnot deamon
```

## Project structure

```
lib/
├── prnot.rb              # Entry point
└── prnot/
    ├── cache.rb           # Local notification cache
    ├── classifier.rb      # Sorts notifications into action/watch/noise
    ├── cli.rb             # Thor CLI commands
    ├── client.rb          # GitHub API client (octokit)
    ├── config.rb          # Config file loading (~/.config/prnot/config.yml)
    ├── daemon.rb          # Background polling loop
    ├── notifier.rb        # Desktop notifications via notify-send
    ├── presenter.rb       # Terminal output formatting
    ├── service.rb         # systemd service management
    ├── url.rb             # GitHub URL resolution
    └── version.rb         # Version constant
bin/
└── prnot                  # Executable
spec/                      # RSpec tests
```
