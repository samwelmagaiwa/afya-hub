import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { AuthService } from 'shared';
import { signal } from '@angular/core';
import { App } from './app';

describe('App', () => {
  const signedIn = signal(false);
  let signedOut = 0;

  beforeEach(async () => {
    signedIn.set(false);
    signedOut = 0;
    await TestBed.configureTestingModule({
      imports: [App],
      providers: [
        provideRouter([]),
        {
          provide: AuthService,
          useValue: {
            signedIn,
            signOut: () => {
              signedOut++;
              return Promise.resolve();
            },
          },
        },
      ],
    }).compileComponents();
  });

  it('shows the title and no sign-out button before sign-in', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    expect(el.textContent).toContain('Compliance');
    expect(el.querySelector('button')).toBeNull();
  });

  it('offers sign-out once signed in', async () => {
    signedIn.set(true);
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    (fixture.nativeElement as HTMLElement).querySelector('button')?.click();
    expect(signedOut).toBe(1);
  });
});
