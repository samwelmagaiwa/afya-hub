import { HttpErrorResponse } from '@angular/common/http';
import { problemMessage } from './problem-message';

describe('problemMessage', () => {
  it('never shows text taken from the response', () => {
    const error = new HttpErrorResponse({
      status: 500,
      error: {
        title: 'java.lang.NullPointerException at tz.healthcare.Secret',
        detail: 'select * from x',
      },
    });
    const message = problemMessage(error);
    expect(message).not.toContain('java');
    expect(message).not.toContain('select');
  });

  it.each([0, 400, 401, 403, 404, 409, 422, 429, 503, 500])('has a message for %i', (status) => {
    expect(problemMessage(new HttpErrorResponse({ status })).length).toBeGreaterThan(10);
  });

  it('copes with a value that is not an HTTP error', () => {
    expect(problemMessage(new Error('x'))).toContain('Something went wrong');
    expect(problemMessage(undefined)).toContain('Something went wrong');
  });
});
