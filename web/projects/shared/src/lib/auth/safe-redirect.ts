/**
 * Where to go after sign-in. Only a path inside the portal is accepted, so a crafted link cannot send a signed-in
 * user to another site (open redirect). Anything else becomes `/`.
 */
export function safeReturnPath(value: unknown): string {
  if (typeof value !== 'string' || value.length === 0 || value.length > 512) {
    return '/';
  }
  if (!value.startsWith('/') || value.startsWith('//') || value.includes('\\')) {
    return '/';
  }
  // eslint-disable-next-line no-control-regex
  if (/[\u0000-\u001f\u007f]/.test(value) || /^\/[a-z][a-z0-9+.-]*:/i.test(value)) {
    return '/';
  }
  if (value.startsWith('/auth/callback')) {
    return '/';
  }
  return value;
}
