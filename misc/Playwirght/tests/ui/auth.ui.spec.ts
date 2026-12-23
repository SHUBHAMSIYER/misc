import { test, expect } from '../../src/fixtures/ui.fixtures';

test.describe('UI - Authentication', () => {
  test('a registered user can sign in through the login form', { tag: ['@smoke', '@ui', '@auth'] }, async ({ loginPage, accountPage, registeredUser }) => {
    await loginPage.open();
    await loginPage.login(registeredUser.credentials.email, registeredUser.credentials.password);

    await expect(accountPage.title).toHaveText('My account');
  });

  test('a user created through the API is already signed in (no login screen)', { tag: ['@smoke', '@ui', '@auth'] }, async ({ signedInPage, accountPage }) => {
    await accountPage.open();

    await expect(signedInPage).toHaveURL(/\/account/);
    await expect(accountPage.title).toHaveText('My account');
  });

  test('a visitor without a session is sent to the login page', { tag: ['@regression', '@ui', '@auth'] }, async ({ page, accountPage }) => {
    await accountPage.open();

    await expect(page).toHaveURL(/\/auth\/login/);
  });

  test('a signed-in user can sign out', { tag: ['@regression', '@ui', '@auth'] }, async ({ signedInPage, accountPage }) => {
    await accountPage.open();
    await expect(accountPage.title).toBeVisible();

    await accountPage.nav.signOut();

    await expect(signedInPage).toHaveURL(/\/auth\/login/);
    await expect(accountPage.nav.signInLink).toBeVisible();
  });

  test('the login screen rejects a wrong password', { tag: ['@regression', '@ui', '@auth'] }, async ({ page, loginPage, registeredUser }) => {
    await loginPage.open();
    await loginPage.login(registeredUser.credentials.email, 'Wrong!Pass#123');

    await expect(page).toHaveURL(/\/auth\/login/);
    await expect(loginPage.errorMessage).toBeVisible();
  });
});
