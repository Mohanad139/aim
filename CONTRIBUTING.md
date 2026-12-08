# Contributing to Aim

## Setup

1. Install Xcode 26 or later and `swift-format` (`brew install swift-format`).
2. Clone the repo and run `make build`. Xcode resolves the Swift packages on the first build.
3. For device testing, set your own team on every target. Do not commit your Team ID.

## Before you open a pull request

```sh
make lint
make test
```

Both must pass; CI runs the same commands on every pull request into `main`.

## Pull requests

- Branch from `main` and keep one change per pull request.
- Write commit subjects in the imperative ("Add pause timer to widget").
- Include a screenshot for any UI change, in light and dark mode.
- Follow [AGENTS.md](AGENTS.md) for code style.
