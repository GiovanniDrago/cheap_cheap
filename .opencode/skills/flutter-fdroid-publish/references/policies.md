# F-Droid inclusion policy preflight

Read this before the interview and before planning any upstream edit. The F-Droid
inclusion policy is a gate, not a checklist item to fill after the MR is written.
Policies change: fetch the live page every time, and use this summary only to structure
the review.

## Sources of truth

- Inclusion policy: <https://f-droid.org/docs/Inclusion_Policy/>
- Anti-Features: <https://f-droid.org/docs/Anti-Features/>
- Quick start: <https://f-droid.org/docs/Submitting_to_F-Droid_Quick_Start_Guide/>
- `fdroiddata` contribution rules:
  <https://gitlab.com/fdroid/fdroiddata/-/blob/master/CONTRIBUTING.md>

Last reviewed: 2026-11-06. Do not treat that date as proof: always check the live page.

If the live page cannot be fetched, say so explicitly, use this summary only as a
fallback, and record the limitation in `policy.warnings`. Never claim the live policy was
verified when it was not.

Tell the user which policy version and date you checked, and what you found. Do this in
Phase 0, before the metadata or the upstream changes are prepared.

## 1. Collect evidence

Run the helper from the app repository:

```bash
scripts/check_policy.py --repo "$APP_REPO"
```

Save the same run with `--json handoff/policy-evidence.json` once the work directory
exists. The JSON is audit evidence; the summary on stdout is enough to start the policy
conversation.

It reports:

- the first and last commit dates, history length in days/months, commit count, and
  activity in the last 90 days;
- license files and a best-effort SPDX guess;
- references to well-known proprietary SDKs in the build files;
- fastlane metadata presence;
- recent tags.

The helper never decides the policy. Review the live policy and the app yourself. Also
inspect:

- `LICENSE`, `COPYING`, `NOTICE`, and the license section of the README;
- `pubspec.yaml`, `pubspec.lock`, `android/app/build.gradle(.kts)`, `settings.gradle(.kts)`,
  and `gradle/libs.versions.toml`;
- Flutter plugins with native proprietary SDKs, and any script that downloads binaries;
- `fastlane/metadata/android/en-US/` for title, descriptions, icon, screenshots, and
  changelogs;
- release tags, release cadence, and issue activity.

## 2. Blocking findings

Do not prepare the MR when a blocking finding applies. Stop before editing and explain it
to the user.

### 2.1 Not free software

The app and every dependency must be FLOSS under a license accepted by DFSG, FSF, GNU, or
OSI. Assets must have a valid license or be public domain. If the license is missing,
custom, or unclear, stop.

### 2.2 Non-free dependencies, tracking, ads

Firebase, Google Play Services, Crashlytics, proprietary analytics, ad SDKs, and similar
components are forbidden unless the app has a FLOSS alternative or a build flavor without
them. Check native plugin dependencies too, not only `pubspec.yaml`.

### 2.3 Build cannot be reproduced from public source

F-Droid must build the app from the published source with a FLOSS toolchain. Prebuilt
Flutter/Android SDK binaries are allowed while Debian packaging is incomplete, but other
prebuilt binaries must come from an allowed source. Never hide a non-free or downloaded
binary with `scanignore`/`novcheck`.

### 2.4 Third-party rights and duplicate application IDs

The app must not infringe copyrights or trademarks, and the application ID must be unique.
Forks need a new application ID, name, icon, and translated strings.

### 2.5 Executable downloads without opt-in consent

The app must not download add-ons, updates, or other executable code unless the user
explicitly opts in with a clear explanation. Opt-out or pre-checked consent is not enough.

### 2.6 Quality and usefulness

The app must be functional, actively maintained, useful to end users, and provide native
features rather than wrapping a website. Demos, abandoned apps, and minor rebrands of
existing apps are not accepted.

### 2.7 Minimum 3 months of active development

F-Droid Quality Control point 6 requires the app to have been actively developed for at
least **3 months**. Reviewers reject new apps with wording such as:

> This app doesn't meet the policy that it needs to be maintained for more than 3 months.

Allowed exceptions, with evidence:

1. the app has proven users;
2. the author already maintains other apps on F-Droid;
3. the app is developed only for an event.

The rule is enforced for new inclusions. For an update, confirm that the app is still
maintained and the author is still active; do not relax the maintenance requirement.

Use the helper output as evidence, then confirm the project's real history. An imported
or squashed repository, old commit dates, or a short burst of generated commits are not
three months of active development. The helper sees Git history only: if development
started before the first commit, ask for verifiable public evidence (releases, changelog,
issue activity) and record it, but do not accept an unverifiable claim. **Never backdate
commits, rewrite history, or invent users to pass the rule.**

If the history is under 3 months and no exception applies:

- mark the finding as blocking in `policy.blocking`;
- do not create the context, branch, or MR;
- explain the finding to the user and offer concrete options:
  1. wait until the project has 3 months of real development, and resubmit then;
  2. provide evidence of real users (downloads, releases, community, issue activity);
  3. show another app the same author maintains on F-Droid;
  4. publish through the author's own or a third-party F-Droid repository now and submit
     to the main repository later;
  5. ask F-Droid for an exception or appeal at <team@f-droid.org> if there is a valid
     reason.
- record the user's decision and stop. Resume only when the blocking condition is gone or
  the user chooses to postpone/withdraw.

### 2.8 Unmaintained or deprecated apps

An app that is no longer maintained, or whose author does not commit to ongoing
maintenance, must not be submitted. This applies to updates too: if upstream is abandoned,
do not open an update MR as if it were active.

## 3. Warnings and anti-features

Some issues do not block inclusion but must be disclosed as F-Droid Anti-Features, for
example non-free network services, tracking, or ads. Check `fdroid lint` and the live
Anti-Features page. Tell the user before filling `AntiFeatures`; never hide a warning.

Do not check the policy box in the MR unless the license, dependencies, and maintenance
claim have all been verified.

## 4. Record the result in `fdroid-context.json`

Every context must contain a `policy` block:

```json
{
  "policy": {
    "checkedOn": "2026-11-06",
    "source": "https://f-droid.org/docs/Inclusion_Policy/",
    "developmentStart": "2025-08-01",
    "developmentMonths": 15,
    "exemption": "",
    "maintenanceCommitment": true,
    "blocking": [],
    "warnings": [],
    "userDecision": "proceed"
  }
}
```

Rules:

- `developmentMonths` is the real elapsed development history, not the last release age.
- `exemption` is empty, `proven-users`, `other-fdroid-apps`, or `event-only`; use one only
  when the evidence exists.
- `maintenanceCommitment` is `true` only after the author (or the user acting with the
  author's confirmation) explicitly confirms they will keep maintaining the app.
- `blocking` must be empty to publish. If it is not empty, stop.
- `warnings` records disclosed anti-features and review notes.
- `userDecision` is `proceed` only after the user has seen the findings. Use `adjust`,
  `postpone`, or `withdraw` when the user chooses another route.
- `checkedOn` must be recent. Re-check the live policy before opening the MR if more than
  7 days have passed.

`scripts/validate_context.py` rejects a context with blocking findings, no maintenance
commitment, or fewer than 3 months without an exemption. This is intentional. If the user
chooses `postpone` or `withdraw`, stop instead of forcing a publication context.

## 5. Message to the user

When a finding is blocking, report it before doing any work. Translate this template into
the user's language and include the evidence:

```text
F-Droid policy preflight: BLOCKED

Finding: development history is 47 days (first commit 2026-09-20), below the
3-month minimum in Quality Control point 6.
Policy: https://f-droid.org/docs/Inclusion_Policy/

Do any of the exceptions apply?
- the app already has proven users;
- you maintain another app that is already on F-Droid;
- the app is developed only for a specific event.

Options:
1. Wait until 2026-12-20 and submit then.
2. Provide evidence of real users.
3. Link another app you maintain on F-Droid.
4. Publish via your own F-Droid repository for now.
5. Ask F-Droid for an exception: team@f-droid.org

I will not open the MR while the policy blocks it. Which option do you want?
```

If the finding is a warning rather than a block, say what it is, why it matters, and ask
whether to proceed with the disclosure. Do not silently accept it.

## 6. Re-check before the MR

The Phase 3 gate must confirm:

- [ ] the live policy was read on `policy.checkedOn`;
- [ ] `policy.blocking` is empty;
- [ ] `policy.maintenanceCommitment` is `true`;
- [ ] the 3-month rule passes or a valid exemption is recorded;
- [ ] warnings and anti-features are disclosed in the MR;
- [ ] the user chose `proceed` with full knowledge of the findings.

If the policy or the app changed after Phase 0, repeat this preflight before pushing.
