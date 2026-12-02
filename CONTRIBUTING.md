# Contributing to LockFeed

Thanks for helping. Every merged contribution counts towards the [contributor rewards pool](CONTRIBUTOR_REWARDS.md).

Please keep in mind that whatever gets merged into `main` goes out in the next Play Store release, and real people use LockFeed every day to stay off their phones. A bug here means someone's lock stops working, so test properly and keep changes small.

## Branches and releases

There is one branch, `main`, and it is protected. Nobody pushes to it directly. Every change comes in as a pull request from your fork, needs CI to pass (`dart`, `kotlin`, `slop`, `checklist`) and needs the maintainer's approval. If you push new commits after an approval, the approval is dropped and the PR is reviewed again. Every PR is also checked for malicious or suspicious code before merging. Anything that adds network calls, new permissions, new dependencies, obfuscated code or changes to workflows gets a much closer look, and may be closed.

Releases are cut by the maintainer from `main`: the version in `pubspec.yaml` is bumped, a `vX.Y.Z` tag is pushed, and the signed app bundle is built and uploaded to Google Play. Signing keys never live in this repository.

## Review rules

LockFeed gets a lot of PRs, many of them AI-generated. To keep review time for real work, a PR is **only reviewed** if all of these hold:

1. **You're in the [LockFeed Discord](https://discord.gg/gC9KsTeyZW)** and your Discord username is in the PR.
2. **The PR fixes an issue you were assigned to.** Comment on the issue to ask for it first. Typo and single-question fixes don't need an issue.
3. **You explain the change in your own words** in the PR, and you can explain it on Discord if asked: what you changed, why, and how you tested it.
4. **The AI disclosure is filled in** honestly (see [AGENTS.md](AGENTS.md)).
5. **CI passes**, including the FixMySlop check.

A check on every PR flags a missing section. PRs that break these rules are closed without review and don't earn rewards.

## Reporting bugs

Install LockFeed from [Google Play](https://play.google.com/store/apps/details?id=com.lockfeed.myapp) and use it, so you know how it really behaves on a phone. A new bug report must include a **screen recording** that shows the problem. Issues without one are closed until it's added.

## Before you start

- **Tiny fixes** (a typo, one wrong fact in a question): just open a PR.
- **Everything else**: ask to be assigned on the issue first.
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
