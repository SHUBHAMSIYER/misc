import type { Locator, Page } from '@playwright/test';
import { NavBar } from './components/NavBar';

export class AccountPage {
  readonly nav: NavBar;
  readonly title: Locator;

  constructor(private readonly page: Page) {
    this.nav = new NavBar(page);
    this.title = page.getByTestId('page-title');
  }

  async open(): Promise<void> {
    await this.page.goto('/account');
  }
}
