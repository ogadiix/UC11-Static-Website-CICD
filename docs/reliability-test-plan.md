# UC11 Controlled Build-Failure Reliability Test Plan

## Purpose
Demonstrate that when a commit breaks build, lint, test, or security checks, **AWS CodePipeline halts in the `Build` stage** and neither **Staging** nor **Production** S3 is modified.

## Pre-Test Safety Checks
1. Confirm `uc11-static-website-cicd-pipeline` is idle or note the current `index.html` `VersionId` in Staging and Production S3:
   ```bash
   aws s3api list-object-versions --bucket uc11-static-website-cicd-staging-382767785200 --prefix index.html
   aws s3api list-object-versions --bucket uc11-static-website-cicd-production-382767785200 --prefix index.html
   ```
2. Never run this test on `main`. Use an isolated test branch (or a controlled temporary commit on `develop` only if testing the `develop`-triggered pipeline, then immediately revert).

## Controlled Failure Procedure (Isolated Branch)
1. Create an isolated branch from `develop`:
   ```bash
   git checkout -b test/build-failure
   ```
2. Introduce a deliberate, harmless lint/test failure (for example, temporarily rename `id="contact"` to `id="contact-broken"` in `website/index.html`, or add a failing assertion in `scripts/test-site.mjs`).
3. Verify locally that `npm run lint` (or `npm test`) exits non-zero.
4. To test in AWS CodePipeline without affecting `develop` history, temporarily point a test run or push on `develop` and immediately revert after observing failure:
   - `Source` (`GitHub_Source`) → **Succeeded**
   - `Build` (`Build_And_Minify`) → **Failed** (`PRE_BUILD` or `POST_BUILD` non-zero exit)
   - `StagingDeploy` → **Not Executed**
   - `ProductionDeploy` → **Not Executed** (unchanged)
   - CloudWatch Alarm `uc11-static-website-cicd-codebuild-failure` (`FailedBuilds >= 1`) → transitions to **ALARM**

## Verification & Restoration
1. Confirm Production S3 (`uc11-static-website-cicd-production-382767785200`) still has the exact same object count and `VersionId`s.
2. Restore the clean branch and delete the test branch:
   ```bash
   git checkout develop
   git branch -D test/build-failure
   ```
3. Capture CloudWatch build failure log screenshot/output for `docs/evidence/README.md` (E14).
