# Contributing to LockFeed

Thanks for helping. Every merged contribution counts towards the [contributor rewards pool](CONTRIBUTOR_REWARDS.md).

## Before you start

- **Small fixes** (typos, wrong facts in a question, small bugs): just open a PR.
- **Bigger changes** (new features, new dependencies, changes to how the lock works): open an issue first and wait for a reply, so your work doesn't go to waste.
- **Easy tasks to start with:** look for the `good first issue` label.

## Setup

```bash
flutter pub get
flutter run
```

Before you push, run the checks:

```bash
flutter analyze
flutter test
cd android && ./gradlew :app:testDebugUnitTest
```

## Pull requests

- One change per PR. Keep it focused.
- Fill in the PR template, including the **AI disclosure** section if any AI tool helped.
- For UI changes, add screenshots. For lock behaviour, say which phone and Android version you tested on.
- Questions must be correct. Add a source for anything that isn't common knowledge.
- UI text is plain English, with no emojis in UI or store text.

## Sign your commits (DCO)

Every commit must carry a `Signed-off-by` line. It certifies that you wrote the change, or otherwise have the right to submit it under the project's license, as set out in the [Developer Certificate of Origin 1.1](https://developercertificate.org/).

```bash
git commit -s -m "Fix the quiz timer on resume"
```

If an AI tool helped, add an `Assisted-by` line with the tool and model:

```
Fix the quiz timer on resume

Signed-off-by: Your Name <you@example.com>
Assisted-by: Claude Code claude-opus-5-5
```

## Licensing of contributions

By contributing, you agree that your contribution is licensed under the [GNU AGPL-3.0](LICENSE), the same license as the project.

The maintainer also publishes LockFeed on Google Play. Your sign-off confirms that your contribution may be distributed in those official builds under the same license.

## Code of conduct

Be kind and constructive. See [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
