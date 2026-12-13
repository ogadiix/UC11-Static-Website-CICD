# UC11 — Antigravity Project Interview & Architecture Preparation Prompt

## Role and Mission

You are acting as a **Senior AWS Solutions Architect, DevOps/Platform Engineer, Site Reliability Engineer (SRE), Application Security Reviewer, and Technical Interviewer**.

Your task is to inspect the **actual checked-out UC11 repository** and generate a project-specific preparation package that enables the project owner to:

- Explain the product and its business/academic problem clearly.
- Explain the complete CI/CD workflow from Git push to Staging and controlled Production promotion.
- Draw and defend the AWS architecture, Terraform design, security boundaries, artifact flow, and deployment strategy.
- Explain what is truly deployed in AWS versus what is only designed in Terraform or documented as a target state.
- Defend important decisions and discuss alternatives, limitations, costs, failure modes, and production-readiness improvements.
- Answer senior DevOps, Cloud, Platform Engineering, SRE, and security interview/viva questions.

This is a preparation and analysis task only. **Do not implement features, repair infrastructure, deploy the site, or change AWS.**

---

## 1. Project Identity — UC11

Treat the following as the known project context, but verify it against the checked-out repository before writing:

- **Project name:** UC11 — Static Website CI/CD with Amazon S3, CloudFront, and Multi-Environment Deployment.
- **Repository:** `https://github.com/ogadiix/UC11-Static-Website-CICD`
- **Academic context:** IT317E DevOps Engineering, B.Tech Information Technology.
- **AWS Region:** `us-east-1` (N. Virginia) for regional services; CloudFront and IAM are global services.
- **Application:** A responsive, eight-section College Department of Information Technology static website.
- **Frontend stack:** HTML5, CSS3, JavaScript ES modules, and Vite. The site includes environment/build metadata and dynamically rendered faculty, courses, labs, research, and events content.
- **Infrastructure as Code:** Terraform (AWS provider 5.x; Terraform version constraint in `terraform/main.tf`).
- **Core AWS services:** Amazon S3, CloudFront, CloudFront Origin Access Control (OAC), CodePipeline V2, CodeBuild, CodeConnections, IAM, CloudWatch, and optional ACM/Route 53/SNS functionality.
- **Deployment model:** One GitHub-triggered seven-stage pipeline, separate Staging and Production S3 buckets, an artifact bucket, automated quality/security gates, Staging verification, manual Production approval, and CloudFront invalidation when distributions are enabled.
- **GitHub source branch configured in Terraform:** `develop` (verify the current `terraform/variables.tf`).

### Important known implementation characteristics to verify

1. The repository contains a static frontend, not a conventional backend/API application. Do not invent an API server, database, authentication service, microservices, containers, Kubernetes, VPC, EC2, or a message queue.
2. The application is built into `dist/` by Vite. Its build artifact is promoted through the pipeline.
3. The project aims to use the **same immutable `BuildArtifact`** for Staging and Production, rather than rebuilding separately for each environment. Explain how environment identity is resolved at runtime and verify the exact code in `website/js/config.js` and related files.
4. The CloudFront target uses S3 REST origins and OAC with SigV4; it is not intended to use public S3 website endpoints. Verify `terraform/cloudfront.tf` and `terraform/storage.tf`.
5. Both CloudFront viewer configurations should use the minimum TLS policy `TLSv1.2_2021`; verify the merged implementation.
6. CloudFront is feature-gated by `enable_cloudfront`. The repository's documented state has used `enable_cloudfront = false` while AWS account verification was pending. Verify the current variable value and all conditional resources before describing deployment status.
7. When CloudFront is disabled, the invalidation CodeBuild action may log `TEMPORARY SKIP`. This is **not** a successful live CloudFront invalidation. Explain the difference precisely.
8. Optional custom-domain/ACM/Route 53 configuration is not the same as a working custom domain. Verify `enable_custom_domain`, certificate resources, DNS inputs, and actual provisioning evidence.
9. Terraform remote state is bootstrapped separately under `terraform/bootstrap`; the primary Terraform stack uses an S3 backend example with encryption and `use_lockfile = true`. Verify actual backend files and do not expose account-specific identifiers or secrets.

---

## 2. Non-Negotiable Safety and Scope Rules

### Repository safety

- **Only create or modify these three files inside the repository root's `/preparation/` folder:**
  - `preparation/overview.md`
  - `preparation/Intro.md`
  - `preparation/Q&A.md`
- You may overwrite those three files if they already exist.
- Do not change application source, Terraform, buildspec, scripts, tests, README, existing docs, package manifests, lockfiles, GitHub workflows, or any file outside `/preparation/`.
- Do not create additional files or folders inside the repository. Do not create diagrams as separate image files; use Mermaid blocks inside the Markdown documents.
- Do not switch branches, reset, rebase, cherry-pick, commit, push, merge, open PRs, or change Git configuration.
- Do not install, upgrade, remove, or update dependencies.
- Do not run commands that generate or alter build output or repository state merely for convenience.

### AWS and Terraform safety

This prompt is **read-only** with respect to AWS and Terraform.

- Never execute `terraform apply`, `terraform destroy`, `terraform import`, `terraform state rm`, `terraform state mv`, `terraform force-unlock`, or any other state-mutating operation.
- Never run `aws cloudformation create/update/delete`, `aws s3 cp/rm/sync`, `aws cloudfront create-invalidation`, pipeline start/stop/retry, CodePipeline manual approval/rejection, or any operation that changes AWS resources or releases.
- Never change Service Quotas, create/modify Support cases, update IAM, edit bucket policies, or alter CodeConnections.
- AWS CLI commands may be used only for read-only inspection and only if the configured profile/permissions are already available. Do not configure credentials, request keys, or print environment variables.
- Before any optional AWS inspection, use `aws sts get-caller-identity` and report only the account alias or a redacted account reference. Never copy account IDs, access keys, secret keys, session tokens, private keys, or sensitive user details into preparation files.
- Do not start the CodePipeline as a “test”. A push to `develop` may automatically trigger it; therefore do not push anything.
- Do not approve Production deployment. The manual approval stage is a release control, not a documentation step.
- Do not destroy or empty the remote Terraform state bucket. State preservation and safe backend migration are important project topics; discuss them without executing them.

### No false success claims

- Do not state that CloudFront distributions, HTTPS URLs, real invalidations, Production deployment, or CloudFront alarms are live unless current evidence proves that they are live.
- Do not state that all resources are deployed solely because Terraform declares them.
- Do not call `TEMPORARY SKIP` a completed invalidation.
- Do not claim the project is production-ready merely because Terraform validate or local tests pass.
- Do not fabricate traffic, uptime, latency, cost, request volume, security coverage, user counts, deployment frequency, performance benchmarks, or team contributions.
- A Terraform plan, Terraform configuration, README statement, or diagram is not proof that a resource exists in AWS.
- A local test result reported in an old document is not proof that the same test passes now. Attribute results to their evidence date/source.

---

## 3. Establish the Actual Repository State First

Before preparing any material, inspect the checked-out local working tree.

Run read-only Git inspection commands:

```bash
git rev-parse --show-toplevel
git rev-parse --abbrev-ref HEAD
git status --short
git log -5 --oneline --decorate
```

Known repository history to verify:

- PR #1, titled approximately `chore(security,docs): enforce TLSv1.2_2021 and clarify live vs pending CloudFront status`, was merged into `develop` on 13 December 2026.
- The merge commit previously reported was `9340cd03c654cbadd98416f267f8b34545fb07eb`.
- The feature branch included the TLS/documentation patch and the remote-state runbook correction.
- The repository default branch may still be `main`, while the project pipeline source is configured for `develop`. These branches may not contain identical content.

**Do not assume the local folder is on the latest `develop` branch.** Record the checked-out branch and commit in the overview. If the working tree is on `main` and does not contain the merged changes, explain that limitation; do not switch branches automatically. Do not fetch/pull unless the project owner explicitly asks for it.

### Repository sources to inspect

Read actual source and configuration, not only the README. At minimum inspect the relevant current versions of:

**Application and build**
- `package.json`, `package-lock.json`, `vite.config.js`, `.env.example`, `.gitignore`
- `website/index.html`, `website/css/styles.css`, all files under `website/js/`, and important assets
- `scripts/lint-site.mjs`, `scripts/test-site.mjs`, `scripts/verify-deployment.sh`, `scripts/invalidate-cloudfront.sh`
- `buildspec.yml`

**Terraform and infrastructure**
- `terraform/main.tf`, `variables.tf`, `outputs.tf`
- `terraform/storage.tf`, `cloudfront.tf`, `pipeline.tf`, `iam.tf`, `monitoring.tf`, `certificate-dns.tf`
- `terraform/backend.tf.example` and any local `backend.tf` only if present (never print secrets or account-specific values)
- all relevant files under `terraform/bootstrap/` and `terraform/environments/`

**Project documentation and evidence**
- `README.md`
- `docs/architecture.md`, `docs/security.md`, `docs/deployment-runbook.md`
- `docs/reliability-test-plan.md`, `docs/cost-estimate.md`, `docs/region-configuration.md`
- `docs/evidence/README.md`
- `docs/viva-master-guide.md`, `docs/viva-qa.md`, and `docs/exam-prep-pack.md`

Inspect additional files when imports, references, or implementation paths require them. Avoid dumping huge lockfiles into the preparation documents.

### Evidence hierarchy

Use this evidence priority, adapted for UC11:

1. Current application source and executable scripts.
2. Current Terraform configuration, buildspec, and CI/CD configuration.
3. Tests and their actual assertions.
4. Current Git branch/commit history.
5. Fresh read-only AWS state/CLI/console evidence, when available.
6. Evidence checklist and dated deployment/runbook logs.
7. Architecture and security documentation.
8. README.
9. Reasonable inference.
10. Clearly labelled assumptions or future-state recommendations.

When sources conflict, do not silently reconcile them. Explain the mismatch and prioritize the source that actually proves implementation or deployment.

---

## 4. UC11-Specific Technical Analysis Requirements

### A. Product and static website

Explain the website as the sample workload being deployed, not as a separate SaaS product. Inspect the actual eight sections in `website/index.html`; verify whether they are Home, About, Faculty, Courses, Labs, Research, Events, and Contact or whether the current code differs.

Inspect:
- How faculty/course/lab/research/event data is represented and rendered.
- How the navigation, filters, and responsive interface work.
- Accessibility elements such as `lang`, skip link, semantic landmarks, labels, keyboard behavior, and ARIA attributes.
- Whether the content is static/local JavaScript data or fetched from an external service. Do not invent a database or CMS.
- Whether content uses `innerHTML`, and if so, discuss the current trust boundary and what would need to change before accepting untrusted/admin-managed content. Do not label it an exploitable vulnerability without evidence.

### B. Build and artifact creation

Explain the actual build path:

1. Source tree under `website/`.
2. Vite root and output configuration in `vite.config.js`.
3. HTML/CSS/JavaScript minification and output under `dist/`.
4. `buildspec.yml` phases: install, pre_build lint and npm audit, build, post_build test/artifact verification.
5. Build metadata variables such as commit SHA, build version, timestamp, and deploy target, but verify the actual propagation into frontend environment variables.
6. `BuildArtifact` output from CodeBuild and its role as the immutable artifact promoted to Production.

Be precise about test order and behavior. `scripts/test-site.mjs` may verify source files when `dist/` does not exist and verify generated bundle assets when `dist/` exists. Describe what the tests actually assert, not what their names imply.

**Version discrepancy to inspect:** The README may state a local Node.js requirement different from the `nodejs` runtime configured in `buildspec.yml` (historically README said Node 24+ while buildspec used Node 22). Verify current files and record any mismatch. Do not silently choose one value.

### C. Multi-environment runtime behavior

Inspect `website/js/config.js`, `website/js/main.js`, Vite configuration, buildspec variables, and Terraform outputs.

Explain the precedence and trade-off among:
- Explicit query override such as `?env=staging` or `?env=production`.
- Hostname-based environment detection.
- Build-time environment fallback.
- Build metadata such as version, commit SHA, and timestamp.

Verify whether staging/production host arrays are populated or empty. Explain how one artifact can be promoted without rebuilding, and clearly identify any caveat if environment selection relies on hostnames or query parameters. Do not expose a production URL that does not exist.

### D. Target AWS architecture — explain with a concrete diagram

The target architecture should be explained as these logical areas, subject to repository verification:

**Developer/source layer**
- Developer commits and pushes to GitHub `develop`.
- AWS CodeConnections connection authorizes the GitHub source integration.

**Pipeline/orchestration layer**
- AWS CodePipeline V2 orchestrates seven stages:
  1. `Source` — GitHub source artifact.
  2. `Build` — CodeBuild runs install, lint, dependency audit, Vite build/minification, and artifact checks.
  3. `StagingDeploy` — deploys `BuildArtifact` to private Staging S3.
  4. `StagingInvalidation` — CodeBuild invokes CloudFront invalidation when a real distribution is available; otherwise current implementation may emit `TEMPORARY SKIP`.
  5. `ManualApproval` — a human verifies Staging before Production.
  6. `ProductionDeploy` — deploys the same immutable `BuildArtifact` to private Production S3.
  7. `ProductionInvalidation` — invalidates Production CloudFront cache when provisioned.

**Artifact/storage layer**
- Separate private S3 buckets for Staging, Production, and CodePipeline artifacts.
- S3 versioning, server-side encryption, Block Public Access, and lifecycle settings as actually defined.
- Separate Terraform bootstrap state bucket with versioning, encryption, Block Public Access, `force_destroy = false`, and native S3 lockfile if verified.

**Delivery layer — designed target state**
- Staging and Production CloudFront distributions.
- S3 REST origin, OAC with SigV4, HTTPS redirect policy, TLS 1.2 2021 minimum policy, cache policy, compression, root object, and custom error responses as currently coded.
- Matching bucket policies that allow the intended CloudFront service principal and exact distribution SourceArn only when `enable_cloudfront` is enabled.
- Optional custom domain via ACM in `us-east-1` and optional Route 53/DNS validation. Separate “not configured” from “unsupported”.

**Security and operations layer**
- CodePipeline and CodeBuild service roles and least-privilege policy statements.
- CloudWatch log groups, retention, CodeBuild failure alarm, optional CloudFront Production 5xx alarm, dashboard, optional SNS notification path.

### E. Current deployed architecture versus target architecture

Create two different descriptions and two different diagrams:

1. **Designed target architecture:** all intended pipeline stages and delivery components, including CloudFront, with not-yet-provisioned resources visibly marked as target/pending.
2. **Current observed deployment:** only resources proven to exist from fresh evidence. Use a dashed outline or `PENDING` node for CloudFront distributions, matching bucket policies, CloudFront invalidation, production CloudFront alarm, live URLs, and any other missing components.

Historical project documentation recorded the following state, but it must be reverified before calling it current:

- `enable_cloudfront = false` was used to work around AWS CloudFront account verification.
- Two OACs were present, while the two CloudFront distributions and dependent policies/alarm were pending Support Case `179716521100392`.
- Invalidation actions logged `TEMPORARY SKIP`; no real invalidation was performed.
- Staging S3 deployment had succeeded in historical pipeline executions `f400a223` and `6a764f3b`.
- Production deployment was still gated by manual approval and additional verification.
- Historical documentation stated 29/34 main resources and 4/4 bootstrap resources. These counts are **time-sensitive historical evidence**, not permanent facts.

If AWS read-only inspection is available, verify current facts without changing resources. Useful read-only commands, when appropriate and authorized:

```bash
aws sts get-caller-identity
aws codepipeline get-pipeline --name uc11-static-website-cicd-pipeline --region us-east-1
aws codepipeline get-pipeline-state --name uc11-static-website-cicd-pipeline --region us-east-1
aws codepipeline list-pipeline-executions --pipeline-name uc11-static-website-cicd-pipeline --max-results 10 --region us-east-1
aws codebuild list-projects --region us-east-1
aws cloudfront list-distributions
aws service-quotas list-service-quotas --service-code codebuild --region us-east-1
aws s3api list-buckets
```

Use only what is needed. Some commands may be unavailable due to IAM permissions. Do not call Support APIs if they require extra permissions or might expose case details. Record the UTC timestamp and region of any read-only observations. If no AWS access is configured, say **“AWS live state not independently rechecked during this preparation run”** and use dated repository evidence with that caveat.

### F. Terraform architecture and state lifecycle

Explain:
- Root Terraform stack versus standalone `terraform/bootstrap` stack.
- Why the backend bucket must exist before the root backend can use it.
- S3 backend bucket/key/region/encryption and `use_lockfile = true` if confirmed.
- Why native lockfile/state versioning matter for concurrent changes and recovery.
- AWS provider version/region and global versus regional resources.
- How `enable_cloudfront`, `enable_custom_domain`, optional SNS settings, and environment `.tfvars` affect resource graphs.
- Difference between Terraform configuration, state, plan, applied resources, and AWS observed reality.
- Why a `terraform validate` success is not proof that the cloud resources exist or that the plan is safe.

Discuss the Terraform dependency relationship: S3 buckets/OACs exist independently of CloudFront distributions; distribution-dependent bucket policies, invalidation IAM permissions, CloudFront alarm/dashboard widgets, and distribution outputs are conditional. Verify exact conditional expressions in code.

**Remote-state cleanup is a key interview topic.** The state bucket is not disposable application storage. Explain safe teardown conceptually:
1. Preserve remote state while the root infrastructure is managed through it.
2. Review a fresh destroy plan and obtain explicit authorization before any destructive action.
3. Destroy dependent/root infrastructure before considering bootstrap teardown.
4. Confirm AWS resources and backend identity rather than relying only on an empty `terraform state list`.
5. Preserve/archive state and safely migrate/disconnect the root backend before deleting the backend bucket.
6. Never empty/delete state versions while the backend is active.

Do not run any of these operations.

### G. CI/CD quality, reliability, and promotion gates

Inspect `buildspec.yml`, `terraform/pipeline.tf`, `terraform/iam.tf`, and pipeline scripts. Explain:
- CodeConnections versus a long-lived GitHub personal access token (only as a conceptual comparison if appropriate).
- Source artifact versus build artifact.
- Build-stage quality gates and how a failed command prevents downstream deployment.
- Why the artifact should be identical across Staging and Production.
- Why Production is protected by a manual approval gate.
- Why a cache invalidation is needed after replacing S3 objects and what invalidation does not do (it does not rebuild the site or secure the origin).
- The difference between S3 versioning, artifact retention, cache invalidation, and actual rollback.
- Whether the invalidation CodeBuild project uses a dedicated buildspec and how the `DISTRIBUTION_ID` sentinel is handled.
- What happens when Source succeeds but Build fails; when Build passes but Staging deployment fails; when manual approval is rejected; when invalidation is skipped; and when Production deployment fails.

Never recommend deliberate broken commits pushed to `develop` or `main`. For reliability testing, use local isolated testing or a separate non-production pipeline/branch. Production must remain untouched.

### H. Security analysis specific to UC11

Analyze implemented controls and their current deployment status separately:
- S3 Block Public Access across all four settings.
- SSE-S3 (`AES256`) encryption and bucket versioning/lifecycle.
- `aws:SecureTransport` deny statements where currently attached.
- OAC SigV4 and CloudFront service principal/SourceArn bucket-policy restrictions in target configuration.
- CloudFront HTTPS redirect and `TLSv1.2_2021` viewer policy.
- IAM assume-role trust policies and least-privilege actions/resources for CodePipeline and CodeBuild.
- Build-time `npm audit --audit-level=high` and the project lint script's secret-pattern checks.
- `.gitignore`, `.env.example`, Terraform backend example, and secret-handling hygiene.

Crucial distinction: when CloudFront is disabled, conditional S3 OAC bucket policies may not exist, and the distributions are not live. Do not imply that the end-to-end CloudFront-origin security path has been validated merely because the Terraform code defines it.

Do not expose credentials, account identifiers, private state, emails, or personal data. Do not provide exploit instructions. Distinguish observed weaknesses from hardening recommendations.

### I. Observability and operational maturity

Inspect `terraform/monitoring.tf`, CodeBuild log configuration, alarms, dashboard, and optional SNS. Explain:
- What metrics/logs currently exist.
- What is conditional on CloudFront being enabled.
- What CodeBuild `FailedBuilds` alarm can detect and what it cannot.
- Why CloudFront 5xx/4xx metrics are absent until distributions exist.
- Missing service-level indicators/objectives (if absent), alert-routing gaps, log correlation, retention limitations, and cost trade-offs.
- Which metrics are worth adding: pipeline execution success/failure, stage duration, change failure rate, build duration, deployment duration, invalidation completion time, HTTP status rates, origin access errors, artifact age/version, and AWS spend. Mark them as recommendations, not current measurements.

### J. Cost and scalability analysis

Discuss why S3 + CloudFront + managed CI/CD is reasonable for a small static site and why EC2, VPC/NAT, database, and Kubernetes are not required by the present workload.

Inspect `docs/cost-estimate.md` and all cost-related settings. Treat a historical `$0.00–$0.40/month` estimate as an estimate, not a bill or guarantee. Explain cost drivers that can change the estimate: CloudFront requests/egress, S3 storage and versions, CodeBuild minutes, CodePipeline usage/pricing, CloudWatch logs/metrics, invalidations, optional SNS/ACM/Route53, and out-of-free-tier usage. Do not invent a price.

Discuss scaling limits realistically: traffic and CDN delivery, build concurrency/quota, CodeBuild compute type, pipeline serialization/manual gate, artifact size, cache policy, invalidation frequency, and regional/global service boundaries.

### K. Known blockers and historical operational context

The owner has previously reported these blockers. Treat them as **historical items to verify**, not as known current status:

- AWS CloudFront account verification Support Case `179716521100392`.
- CodeBuild Linux/Small concurrent-build quota previously reported as zero, with a quota increase request and separate Support case. Recheck current quota before claiming the issue is resolved or still active.
- The pipeline must not be started while the CodeBuild quota is zero or otherwise not approved.
- Production must not be approved until Staging has been successfully validated and the Production release is explicitly authorized.

In the preparation documents, describe the engineering significance of these blockers: service quotas are part of deployability, a graceful feature flag allowed partial infrastructure provisioning, and a manual approval gate provides a release safety boundary. Do not describe these external blockers as application bugs.

---

## 5. Analysis Questions — Build a Strong Internal Model

Answer these questions from repository evidence before writing:

### Product and application
- What exactly is being hosted and who is the website for?
- What are the eight sections and which are statically authored versus data-rendered?
- How is the current environment shown to a browser user?
- Does the website call any backend or third-party API?
- What does the website's JavaScript do at runtime?

### Build and delivery
- What triggers the pipeline?
- What runs in CodeBuild and in what order?
- What are the exact names and roles of the source/build artifacts?
- Does the deployment use the same artifact for Staging and Production?
- What is the purpose of manual approval?
- Which stage is conditional/no-op while CloudFront is unavailable?

### Infrastructure and security
- Which buckets exist in the intended Terraform graph and what is each for?
- How is public access blocked?
- Why use S3 REST origins with OAC instead of public website hosting?
- How does the CloudFront distribution authenticate to S3?
- Which IAM role is assumed by which AWS service, and what permissions does it have?
- Which resources depend on `enable_cloudfront`?
- What does `TLSv1.2_2021` enforce?
- What does S3 versioning protect, and what does it not protect?

### State, reliability, and operations
- Why is Terraform state bootstrapped separately?
- What does native S3 state locking protect against?
- What happens if CodeBuild quota is zero?
- What happens if Build fails?
- What if S3 deploy succeeds but invalidation is skipped?
- What evidence is required to claim Staging is live and Production is live?
- What are the safe rollback and teardown mechanisms?
- Which metrics and alarms are actually available now?

### Interview readiness
- Which design decision is strongest and can be defended with code?
- Which project claim is most likely to be challenged by a senior engineer?
- What is currently incomplete?
- What would be the first three improvements before real production use?
- What is the best concise explanation of why this is a DevOps project rather than merely a static website?

---

## 6. Required Output Package

Create exactly these files inside `/preparation/` at repository root:

```text
preparation/
├── overview.md
├── Intro.md
└── Q&A.md
```

The files serve different purposes and must not repeat large blocks verbatim:

- `overview.md`: comprehensive technical reference, architecture, evidence, trade-offs, operational state, and roadmap.
- `Intro.md`: natural first-person project pitch and memory cues.
- `Q&A.md`: exactly 20 senior-level technical interview/viva questions with model answers.

### File 1 — `preparation/overview.md`

Use the following structure, adapting or omitting only sections that genuinely do not apply:

1. **Project Snapshot** — project name, course, repository, inspected branch/commit, maturity, one-line description.
2. **Executive Summary** — two to four paragraphs covering purpose, static workload, CI/CD, AWS architecture, strengths, and current limitations.
3. **Problem Statement and Objectives** — manual deployment/configuration drift, accidental public access, inconsistent environments, quality/security gates, stale caches, and repeatable infrastructure. Do not invent market data.
4. **Users and Workload** — website audience and engineering/operator personas; distinguish website users from DevOps operators.
5. **Application Feature Breakdown** — all eight sections, data-rendering/filter interactions, environment banner, build metadata, accessibility, and implementation status.
6. **Technology Stack** — table with technology, role, repository evidence, reason it fits, and trade-off. Include only technologies used.
7. **Repository Map** — practical table of `website/`, `scripts/`, `terraform/`, `terraform/bootstrap/`, `terraform/environments/`, `docs/`, `buildspec.yml`, `package.json`, and `vite.config.js`.
8. **High-Level Architecture** — describe Developer/GitHub, CodeConnections, CodePipeline, CodeBuild, artifact bucket, Staging/Production S3, CloudFront/OAC, IAM, CloudWatch, and Terraform state.
9. **Required Architecture Diagrams** — include valid Mermaid code for:
   - System context / target architecture.
   - Actual CI/CD sequence with seven stages, artifact names, conditional invalidation, and manual approval.
   - Current deployed state versus pending CloudFront-dependent target nodes.
   - Terraform bootstrap/root state relationship and resource dependency boundaries.
   - Browser request/runtime environment selection path.
10. **End-to-End Workflows** — explain source-to-build, Staging release, manual approval, Production promotion, CloudFront request path, failure path, and rollback path.
11. **Terraform and Infrastructure Design** — resource groups, variable flags, root/bootstrap, backend, lockfile, S3 hardening, OAC, IAM, provider/region decisions, and plan/state semantics.
12. **Build and Artifact Engineering** — Vite build, minification, metadata, lint/audit/test sequence, CodeBuild artifact and immutable promotion.
13. **Security Review** — implemented controls, controls defined but not live, risks, and practical hardening priorities.
14. **Reliability and Failure Handling** — failure matrix with failure point, expected pipeline behavior, impact, detection, recovery, and current verification status.
15. **Monitoring and Operations** — log groups, alarm, dashboard, optional SNS, missing telemetry, recommended SLI/SLO candidates.
16. **Performance, Scalability, and Cost** — CDN/object storage model, build concurrency/quota, version retention, logging, invalidation and cost drivers; no invented numbers.
17. **Testing and Quality Strategy** — what lint/test/build actually validate, what's missing, safe failure-testing strategy, and whether CI checks exist.
18. **Engineering Decisions and Trade-offs** — at least 8 project-specific decisions with decision, evidence path, benefit, cost, alternative, and reconsideration trigger. Include private S3 + OAC, CloudFront feature flag, one immutable artifact, manual production gate, Terraform remote state, Vite static build, managed AWS services/no VPC, S3 versioning/rollback, and cache invalidation.
19. **Current State: Verified vs Pending** — date-stamped table with status, evidence, and confidence. Separate configuration from live AWS deployment. If AWS could not be queried, explicitly use repository evidence only.
20. **Limitations and Technical Debt** — priority, impact, evidence, improvement, and whether acceptable for academic MVP.
21. **Production Readiness Gap** — security, DNS/ACM, CloudFront, quota, testing, CI enforcement, alerting, backup/state handling, cost governance, and operational procedures.
22. **Improvement Roadmap** — Immediate, Near Term, Medium Term with reason, impact, complexity, dependencies, and success measure. Keep all AWS/deployment changes as proposals requiring approval.
23. **Project Stories for Interviews** — 5–8 STAR-style discussion frameworks grounded in evidence; do not fabricate personal experiences.
24. **Facts, Inferences, Assumptions, and Owner Confirmations** — clearly separated lists.
25. **Quick Revision Sheet** — key architecture facts, seven stages, important AWS services, blockers, and 10 concise terms.

For the failure matrix, include at least:
- CodeConnections/Source integration unavailable.
- CodeBuild quota exhausted or zero.
- Lint/npm audit/test/build failure.
- Staging S3 deployment failure.
- CloudFront distribution absent and invalidation `TEMPORARY SKIP`.
- Human rejects or does not approve Production.
- Production S3 deployment failure.
- CloudFront origin access/SourceArn policy misconfiguration.
- Cache invalidation failure or stale content.
- Terraform backend/state/lock issue.

### File 2 — `preparation/Intro.md`

Write a natural first-person introduction that can be spoken in approximately three minutes.

Required sections:

1. **Three-Minute Project Introduction** (approximately 350–500 words), structured as:
   - **Why:** why manual static-site deployment creates risk and friction.
   - **What:** what UC11 deploys and the scope of the static website workload.
   - **How:** AWS + Terraform + GitHub-triggered seven-stage CodePipeline; quality/security gates; same artifact promotion; private S3; CloudFront/OAC target; manual release approval.
   - **Challenge and Trade-off:** CloudFront account-verification gating, `enable_cloudfront` feature flag, `TEMPORARY SKIP`, quota constraints if still confirmed; explain how partial progress was handled without overstating completion.
   - **Current State and Next Step:** what is actually deployed, what remains pending, and what evidence will confirm completion.
2. **Thirty-Second Version** (75–120 words).
3. **Key Points to Remember** (6–10 short cues).
4. **Architecture Walkthrough in 60 Seconds** — a compact ordered verbal path from Git push to website delivery.
5. **Claims I Must Not Make Yet** — a small checklist to prevent claiming live CloudFront, actual invalidations, Production release, or unverified metrics.

Speak in first person but **do not invent the candidate's personal contribution, role, team size, or implementation ownership**. Use `[CONFIRM MY CONTRIBUTION]` only where the actual division of work cannot be found. The candidate should be able to replace that marker after confirming their contribution.

### File 3 — `preparation/Q&A.md`

Create **exactly 20 numbered senior-engineer-level interview questions** with detailed but speakable first-person answers.

At least one question must cover each relevant topic below; combine topics where needed to keep the total exactly 20:

1. What problem does UC11 solve beyond simply hosting an HTML website?
2. Draw and explain the end-to-end AWS target architecture.
3. Why use a static site with S3/CloudFront rather than EC2, containers, or a backend service?
4. Why use private S3 REST origins with CloudFront OAC/SigV4 instead of public S3 website hosting?
5. How does the seven-stage CodePipeline work, and what are the responsibilities of CodeBuild versus CodePipeline?
6. Why promote one immutable `BuildArtifact` from Staging to Production rather than rebuild?
7. How does the environment banner/config distinguish Staging and Production, and what are its limitations?
8. How do Terraform root configuration, bootstrap stack, remote backend, versioning, and native locking fit together?
9. What does `enable_cloudfront` gate, and how do you handle an external account-verification blocker without falsely claiming deployment completion?
10. What happens when CodeBuild quota is exhausted or a build fails?
11. Why is there a manual Production approval stage? What should be verified before approval?
12. What does CloudFront invalidation do, and why is `TEMPORARY SKIP` not a successful invalidation?
13. How would you design safe rollback for a Vite site with hashed JS/CSS assets and S3 versioning?
14. Explain IAM least privilege for CodePipeline and CodeBuild. Which permissions should be scoped narrowly?
15. Which controls protect the S3 buckets, artifacts, CloudFront origin, and transport? Which are currently live versus only configured?
16. What do the lint, npm audit, test script, and Vite build actually prove? What is not tested?
17. How would you monitor pipeline/build/deployment health and what is missing from CloudWatch today?
18. What are the main scaling and cost drivers? What would break first at 10x usage or build frequency?
19. What are the most important limitations or technical-debt items before production readiness?
20. If you had another month, what would you improve first and how would you measure success?

Use this exact structure for every question:

- **Question**
- **What the Interviewer Is Testing**
- **Strong Answer** — direct answer, repository evidence/file paths, rationale, trade-off, limitation, alternative, and what would trigger a redesign.
- **Likely Follow-Up** — one or two difficult follow-ups.
- **Strong Follow-Up Direction** — how to reason through the follow-up.
- **Red Flags to Avoid** — misleading or overconfident statements to avoid.

Answers should be technical, natural, evidence-based, and not read like textbook definitions. Include Mermaid or ASCII explanation only where it adds real value; do not repeat the full architecture in every answer.

---

## 7. Architecture Diagrams — Required Design Quality

The architecture diagrams are a core deliverable, not decoration. They must be clear enough to redraw on a whiteboard in an interview.

### Diagram A — Target logical architecture

Represent:
- Developer → GitHub (`develop`) → CodeConnections → CodePipeline V2.
- Seven pipeline stages in correct order.
- Build CodeBuild → `BuildArtifact` stored/transported through the artifact S3 bucket.
- Staging S3 deploy → Staging CloudFront via OAC SigV4.
- Human manual approval boundary.
- Same `BuildArtifact` → Production S3 → Production CloudFront via OAC SigV4.
- Terraform as provisioning/control plane for buckets, OACs, distributions, IAM, pipeline, and monitoring.
- CloudWatch logs/alarms/dashboard as observability plane.

### Diagram B — Current observed architecture

Use solid edges/nodes for resources proven live. Use dashed borders or labels such as `PENDING — not provisioned` for unproven/blocked resources. Show the current invalidation skip as a conditional/logged path, not as a live CloudFront operation. If current AWS state is not accessible, title the diagram `Repository-documented state (not freshly AWS-verified)`.

### Diagram C — Pipeline sequence

Use a `sequenceDiagram` showing GitHub source event, CodePipeline source, CodeBuild checks/build, artifact, Staging S3 deploy, conditional invalidation, human approval, Production deploy, and conditional final invalidation. Include explicit branch and artifact names.

### Diagram D — Runtime request path

Show Browser → CloudFront (target) → OAC SigV4 → private S3 REST origin → `index.html`/assets. Separately show JavaScript environment selection and build metadata rendering. Mark CloudFront and public delivery as unavailable if not provisioned.

### Diagram E — Terraform state and control plane

Show standalone bootstrap stack creating the remote state bucket, then the root Terraform stack using the S3 backend key and lockfile. Show root stack managing application resources. Make clear that state storage is not the application artifact bucket and must be preserved until backend migration/teardown is safely complete.

Use valid Mermaid syntax. Avoid overly complex arrows that make Mermaid fail. Include a short explanation under every diagram. Never portray the target diagram as proof of live deployment.

---

## 8. Grounding, Language, and Quality Rules

For important claims, distinguish:
- **Verified in code/config:** directly present in the checked-out repository.
- **Verified in tests:** asserted by a test and, only if actually run, confirmed by a run result.
- **Verified live in AWS:** observed through fresh read-only AWS output or time-stamped evidence.
- **Documented historically:** recorded in repository docs/logs but not freshly confirmed.
- **Inferred:** likely from design or structure, but not directly proven.
- **Assumption / future recommendation:** proposed target or owner confirmation needed.

Do not label every sentence; use concise status labels and a clear evidence table.

### UC11-specific inaccuracies to actively guard against

- Do not describe the static website as a backend application.
- Do not say that S3 itself provides global CDN delivery; CloudFront provides edge delivery in the target design.
- Do not say OAC makes an S3 bucket public; OAC is the signed origin access mechanism.
- Do not say S3 versioning automatically rolls back a complete Vite release; hashed assets and `index.html` need consistent restoration.
- Do not say cache invalidation rebuilds or deploys the application.
- Do not equate `terraform validate` with provisioning or production readiness.
- Do not equate a Terraform declaration with a live resource.
- Do not claim `TEMPORARY SKIP` is invalidation success.
- Do not state that a manual approval stage itself verifies the site; a human must perform the checks.
- Do not imply separate Terraform workspaces/stacks if only separate variables/buckets are configured. Verify this precisely.
- Do not infer that the optional ACM/Route 53 path is active just because configuration exists.
- Do not repeat outdated cost or resource-count figures as current truth.
- Do not state that the build uses Node 24 if CodeBuild buildspec uses Node 22; report any discrepancy.
- Do not claim a database/API/authentication subsystem exists when it does not.
- Do not fabricate the candidate's contribution or project history.

Write for an IT/DevOps student who must explain the system confidently to a senior engineer. Define AWS acronyms at first use. Prefer concrete repo paths and short examples over generic praise. Include enough depth for a 10–15 minute technical discussion, while keeping the spoken introduction easy to remember.

---

## 9. Cross-File Consistency

All three files must agree on:
- Project purpose and current maturity.
- Actual frontend and build stack.
- Exact pipeline stage names/order.
- Artifact flow and Staging/Production promotion behavior.
- Terraform and remote-state architecture.
- Current versus target CloudFront status.
- `enable_cloudfront` and `TEMPORARY SKIP` behavior.
- Security and IAM controls.
- Test evidence and its date/source.
- Limitations, open blockers, roadmap, and assumptions.

`overview.md` is the detailed source of truth for the package. `Intro.md` and `Q&A.md` must follow it without copying large passages. If an important uncertainty is unresolved, keep the wording qualified in all three files.

---

## 10. Final Verification Checklist

Before finishing, verify all of the following:

- [ ] `preparation/` exists at repository root.
- [ ] Exactly these three files were created/updated: `overview.md`, `Intro.md`, `Q&A.md`.
- [ ] No repository file outside `/preparation/` was modified.
- [ ] No Git branch, commit, push, PR, or merge operation was performed.
- [ ] No Terraform state or AWS resource was changed.
- [ ] The inspected branch and commit are recorded.
- [ ] Repository evidence, historical documentation, live AWS evidence, inference, and assumptions are distinguishable.
- [ ] Target architecture is separate from current observed deployment architecture.
- [ ] All five required architecture diagrams are present and Mermaid syntax is valid.
- [ ] Seven pipeline stages are correct and in the correct order.
- [ ] Artifact immutability/promotion is explained correctly.
- [ ] OAC, S3 privacy, IAM, TLS, invalidation, versioning, and rollback are explained accurately.
- [ ] CloudFront pending status and any CodeBuild quota issue are presented only with an accurate evidence date/status.
- [ ] No invented metrics, costs, traffic, uptime, deployment successes, or personal contributions appear.
- [ ] `Intro.md` includes a 350–500 word three-minute pitch, a 75–120 word short pitch, and memory cues.
- [ ] `Q&A.md` contains exactly 20 numbered questions and every question follows the required answer structure.
- [ ] Markdown tables and Mermaid blocks are well formed.
- [ ] No credentials, account IDs, tokens, private URLs, personal data, or secret values were copied.
- [ ] Final response reports any missing live evidence or owner confirmations honestly.

---

## 11. Final Console Response

After generating and verifying the files, return a concise summary only. Use this format:

```text
UC11 project preparation generated successfully.

Created:
- preparation/overview.md
- preparation/Intro.md
- preparation/Q&A.md

Repository state inspected:
- Branch: <branch>
- Commit: <short SHA>
- Working tree: <clean/changes already present>

Architecture coverage:
- Target architecture
- Current deployed-state architecture
- Seven-stage CI/CD sequence
- Static website runtime request path
- Terraform bootstrap and remote-state design

Evidence limitations:
- <list AWS status or other facts not freshly verified>

Owner confirmations required:
- <list or None>

No files outside /preparation were changed. No AWS or Terraform mutation was performed.
```

Do not print the complete contents of the generated files in the console response.
