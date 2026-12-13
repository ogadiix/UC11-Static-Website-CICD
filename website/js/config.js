/**
 * Environment-specific configuration for UC11.
 * Resolves STAGING vs PRODUCTION dynamically by hostname when deployed
 * from a single immutable build artifact, falling back to Vite build-time env.
 */
export function getEnvironmentConfig() {
  const host = typeof window !== 'undefined' ? window.location.hostname : '';
  const params =
    typeof window !== 'undefined' ? new URLSearchParams(window.location.search) : null;
  const queryEnv = params?.get('env')?.toUpperCase();

  let envName = (import.meta.env.VITE_APP_ENV || 'STAGING').toUpperCase();

  if (queryEnv === 'STAGING' || queryEnv === 'PRODUCTION') {
    envName = queryEnv;
  } else if (host.startsWith('staging.') || host.includes('staging')) {
    envName = 'STAGING';
  } else if (host.startsWith('www.') || host.includes('prod')) {
    envName = 'PRODUCTION';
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
    buildTimestamp: import.meta.env.VITE_BUILD_TIMESTAMP || new Date().toISOString().slice(0, 16) + 'Z',
  };
}
