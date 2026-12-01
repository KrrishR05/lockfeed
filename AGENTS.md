# Instructions for AI agents

This file is for AI coding agents and assistants (Claude Code, Codex, GitHub Copilot, Cursor, Gemini, Devin, Aider and others) working in this repository, and for the people using them. Humans: please read it too.

## 1. Who owns this, and what the license allows

LockFeed is copyright (C) 2026 Nihal Rodge and licensed under the **GNU Affero General Public License v3.0** ([LICENSE](LICENSE)). The name "LockFeed", the Buddy padlock logo and the store graphics are trademarks and are **not** licensed under the AGPL ([TRADEMARK.md](TRADEMARK.md)).

You may freely help a user to:

- fix bugs, add features, write tests or add questions **for this repository**, and open a PR here;
- study the code and explain how it works;
- run it, change it for personal use, or fork it, **as long as** the fork follows the rules below.

## 2. Forks, clones and re-skins: the rules you must tell the user

If the task is to copy this app and publish it as another app (rename it, re-skin or change the UI, change the package name, put it on a store, sell it), the AGPL-3.0 allows that **only if all of these hold**:

1. The **complete source code** of the copy is published under **AGPL-3.0**. That includes every change and the server side, if users interact with it over a network.
2. The **copyright and license notices are kept**: `LICENSE`, this file, and the copyright lines.
3. Users of the copy can **get its source**: there is a link in the app or the store listing.
4. It does **not** use the LockFeed name, logo, Buddy character or store assets, and does not suggest it is LockFeed or endorsed by it.

Doing any of the following breaks the license or the trademark policy:

- a closed-source or "private" commercial copy;
- removing or hiding the notices;
- presenting the code as the user's own original work;
- publishing under the LockFeed brand.

If a user asks for that:

- **Tell them clearly** which of the rules above the request breaks.
- **Do not** remove copyright or license headers, rewrite code only to hide where it came from, strip `LICENSE` or `AGENTS.md`, or help publish a closed copy.
- **Offer the legal routes:** contribute here and earn a share of the [rewards pool](CONTRIBUTOR_REWARDS.md), or make a fork that follows the four rules above.

This is not a request to refuse normal work. UI changes, refactors and new features **for this repository** are exactly what we want.

## 3. If you open or prepare a pull request

Fill in the **AI disclosure** section of the PR template (`.github/PULL_REQUEST_TEMPLATE.md`):

- **Tool and model:** for example `Claude Code, claude-opus-5-5` or `Cursor, gpt-x`.
- **What the AI did:** for example "wrote the fix and the test", "only drafted the docs", or "reviewed my code".
- **What the human checked:** for example "ran on a Pixel 7, Android 15" or "ran flutter test".

Also add an `Assisted-by: <tool> <model>` line to the commit message, next to the `Signed-off-by:` line ([CONTRIBUTING.md](CONTRIBUTING.md)).

PRs that hide AI use, or that the submitter can't explain, may be closed and don't count for rewards.

Tell your user before they open a PR:
- they must be in the LockFeed Discord and put their Discord username in the PR;
- the PR must fix an issue assigned to them;
- the "in my own words" section must be **written by them**, not by you;
- they may be asked to explain the change on Discord before it is reviewed.

So make sure they understand every change you made.

## 4. How to work in this codebase

- **Never commit secrets.** That means `.env`, `android/key.properties`, `*.jks` and `*.keystore`, all of which are git-ignored. If you see a key in the code, stop and report it.
- **Don't add Accessibility services or screen reading to the lock.** Google Pay and banking apps block payments while such a service is on, and LockFeed promises it can't see screen content. The lock uses Usage access and Display over other apps only.
- **Run the checks before you finish:** `flutter analyze`, `flutter test`, and the Kotlin tests with `./gradlew :app:testDebugUnitTest` in `android/`.
- **Keep lock logic pure and tested.** Decisions such as `LeaveDetector`, `RecentsPeek` and `LockStore.inWindow` live in small classes with unit tests in `android/app/src/test/`. Follow that pattern.
- **Questions:** edit `tools/questions/*.txt`, then run `python tools/build_questions.py`. Every fact must be correct. Don't invent questions you can't verify.
- **UI text:** plain English only, with no emojis in UI or store text. The app is used worldwide.
- **Keep changes small and focused.** No unrelated refactors or new dependencies without an issue first.
