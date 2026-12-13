/**
 * Environment-specific configuration for UC11.
 * Resolves STAGING vs PRODUCTION dynamically so a single immutable BuildArtifact
 * can be promoted from Staging to Production without rebuilding.
 *
 * Precedence:
 * 1. Explicit URL query override (?env=production or ?env=staging)
 * 2. Configured CloudFront or custom domain hostnames (populated after apply)
 * 3. Build-time fallback (VITE_APP_ENV), defaulting safely to STAGING
 */

// Populate with actual provisioned hostnames only after Terraform creates CloudFront.
const STAGING_HOSTS = [];
const PRODUCTION_HOSTS = [];

export function getEnvironmentConfig() {
  const host = typeof window !== 'undefined' ? window.location.hostname.toLowerCase() : '';
  const params =
    typeof window !== 'undefined' ? new URLSearchParams(window.location.search) : null;
  const queryEnv = params?.get('env')?.toUpperCase();

  let envName = (import.meta.env.VITE_APP_ENV || 'STAGING').toUpperCase();

  if (queryEnv === 'STAGING' || queryEnv === 'PRODUCTION') {
    envName = queryEnv;
  } else if (PRODUCTION_HOSTS.includes(host) || host.startsWith('www.')) {
    envName = 'PRODUCTION';
  } else if (STAGING_HOSTS.includes(host) || host.startsWith('staging.')) {
    envName = 'STAGING';
  }

  const isProduction = envName === 'PRODUCTION';

  return {
    envName,
    isProduction,
    bannerMessage: isProduction
      ? 'Live Academic Portal — Approved Production Release'
      : 'Pre-production verification environment — Pending approval before production',
    buildVersion: import.meta.env.VITE_BUILD_VERSION || '1.0.0',
    commitSha: import.meta.env.VITE_COMMIT_SHA || 'local-dev',
    deployTarget: import.meta.env.VITE_DEPLOY_TARGET || 'S3 + CloudFront (OAC)',
    buildTimestamp:
      import.meta.env.VITE_BUILD_TIMESTAMP || new Date().toISOString().slice(0, 16) + 'Z',
  };
}
