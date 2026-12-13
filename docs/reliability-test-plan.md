# UC11 Controlled Build-Failure Reliability Test Plan

## Purpose
Demonstrate that when a change fails lint, security audit, build, or artifact tests, **CodeBuild halts before `StagingDeploy` and `ProductionDeploy`**, leaving Production S3 completely untouched.

## Safety Rules
- **Never** push a deliberately broken commit to `develop` or `main`.
- **Never** modify Production S3 (`uc11-static-website-cicd-production-382767785200`) during reliability testing.
- Use either a local isolated branch (`test/build-failure`) or a dedicated non-production test pipeline/branch.

## Controlled Failure Procedure (Isolated Branch / Non-Production Test)
1. Record current `index.html` `VersionId`s in Staging and Production S3:
   ```bash
   aws s3api list-object-versions --bucket uc11-static-website-cicd-staging-382767785200 --prefix index.html
   aws s3api list-object-versions --bucket uc11-static-website-cicd-production-382767785200 --prefix index.html
   ```
2. Create an isolated local branch:
   ```bash
   git checkout -b test/build-failure
   ```
3. Introduce a harmless lint/test failure locally (e.g., temporarily remove `id="contact"` in `website/index.html`) and verify `npm run lint` exits non-zero.
4. *(If testing in AWS)* Point an isolated non-production test pipeline at `test/build-failure` (never `develop` or `main`) and observe:
   - `Source` → **Succeeded**
   - `Build` (`Build_And_Minify`) → **Failed** (`PRE_BUILD` / `POST_BUILD` non-zero exit)
   - `StagingDeploy` & `ProductionDeploy` → **Not Executed**
   - `uc11-static-website-cicd-codebuild-failure` CloudWatch alarm → **ALARM**

## Tests Currently Unavailable (Pending CloudFront Case `179716521100392`)
- **Live CloudFront `5xxErrorRate` Alarm Test (`production_5xx`)**: Cannot be performed until CloudFront distributions are provisioned.
- **Live CloudFront Cache Invalidation Failure/Recovery Test**: Cannot be performed while invalidation stages run in `TEMPORARY SKIP` mode.

## Restoration
```bash
git checkout develop
git branch -D test/build-failure
```
Verify Production S3 object versions remain identical to Step 1.
