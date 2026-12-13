import { safeReturnPath } from './safe-redirect';

describe('safeReturnPath', () => {
  it('keeps a path inside the portal', () => {
    expect(safeReturnPath('/audit')).toBe('/audit');
    expect(safeReturnPath('/audit?action=ROLE_GRANTED')).toBe('/audit?action=ROLE_GRANTED');
  });

  it.each([
    'https://evil.example/steal',
    '//evil.example',
    '/\\evil.example',
    '\\\\evil.example',
    '/javascript:alert(1)',
    '/data:text/html,x',
    'audit',
    '',
    '/a\nb',
    '/a\u0000b',
    '/auth/callback?code=1',
    `/${'a'.repeat(600)}`,
  ])('replaces %j with the home page', (value) => {
    expect(safeReturnPath(value)).toBe('/');
  });

  it('replaces anything that is not a string', () => {
    expect(safeReturnPath(null)).toBe('/');
    expect(safeReturnPath(undefined)).toBe('/');
    expect(safeReturnPath({ path: '/audit' })).toBe('/');
  });
});
