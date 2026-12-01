# Contributing to ConcertLighter

Thanks for your interest in ConcertLighter. This guide covers how to set up the repository, run the checks, and submit changes.

By participating you agree to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Before You Start

- For anything beyond a small fix, open an issue first so the approach can be agreed before you write code.
- Read [AGENTS.md](AGENTS.md) for the architecture (MVVM layers) and the settled architectural invariants. Changes that break them will not be accepted.
- Read the relevant [ADRs](docs/decisions/) and [specs](docs/specs/) before changing the flame engine, the audio engine, or microphone handling.

## Development Setup

Requirements:

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.27 or newer (stable channel)
- Node.js 22 and npm, for the commit message tooling
- Optional: Android SDK and JDK 17+, or Xcode and CocoaPods, for mobile builds

Install the app dependencies:

```bash
flutter pub get
```

Install the repository tooling. This also installs the Git hooks through [husky](https://typicode.github.io/husky/):

```bash
npm ci
```

The `commit-msg` hook checks every commit message with [commitlint](https://commitlint.js.org/).

## Running the Checks

```bash
dart analyze              # Static analysis (zero warnings policy)
flutter test              # Unit and widget tests
flutter test --coverage   # Tests with an LCOV coverage report
```

CI runs `dart analyze` and `flutter test` on every pull request, and lints the pull request's commit messages.

Sensors, audio, the microphone, and the camera use fakes in `test/test_helpers/` so the suite runs headless. For changes to those areas, also try the app on a real device.

## Commit Messages

Commits follow [Conventional Commits](https://www.conventionalcommits.org/), enforced by commitlint:

```text
<type>(<optional scope>): <subject>

<body: what changed and why>
```

- Types: `feat`, `fix`, `docs`, `test`, `refactor`, `perf`, `build`, `ci`, `chore`, `style`, `revert`.
- Common scopes: `shader`, `flame`, `sensors`, `audio`, `mic`, `camera`, `customizer`, `skins`, `l10n`, `docs`.
- Use the imperative mood ("Add", not "Added") and keep the subject short.
- Keep history linear: rebase on `main` instead of merging it into your branch.

## AI-Assisted Contributions

You are free to use AI tools. Whoever or whatever wrote the code, you are its author and you are responsible for it.

By submitting a contribution, you confirm that:

- **You own it.** Commits are authored by you alone. Do not add `Co-Authored-By` lines, for AI tools or anyone else, or "generated with" notices to commits or pull requests. commitlint rejects `Co-Authored-By` lines.
- **You have reviewed and understood it.** You can explain every change and answer review questions about it.
- **You have tested it.** It builds, passes the checks above, and does what you say it does.
- **You have the right to submit it.** It can be released under the project's license, and it contains no code or assets copied from sources with incompatible terms.
- **You will stand behind it.** Fixing the problems found in review is your job, including in code a tool generated.

Pull requests whose author cannot explain or has not verified them may be closed.

## Pull Requests

1. Fork the repository and create a branch from `main`.
2. Add tests for any behavior change. For bug fixes, add a test that fails without the fix.
3. Run the checks above and make sure they pass.
4. Add an entry under `[Unreleased]` in [CHANGELOG.md](CHANGELOG.md) for user-visible changes.
5. Open a pull request and fill in the template.

## Licensing

ConcertLighter is licensed under the [Mozilla Public License 2.0](LICENSE).

Every hand-written source file starts with SPDX headers. Add them to new files:

```dart
// SPDX-FileCopyrightText: 2026 Your Name
// SPDX-License-Identifier: MPL-2.0
```

New images, sounds, or other assets must be your own work or carry a license compatible with the MPL 2.0. Record where an asset comes from and its license in [assets/README.md](assets/README.md).

By submitting a contribution, you agree that it is licensed under the same license as the files it changes.
