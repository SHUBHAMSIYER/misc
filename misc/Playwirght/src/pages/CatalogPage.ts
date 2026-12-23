import type { Locator, Page } from '@playwright/test';
import { NavBar } from './components/NavBar';

export class CatalogPage {
  readonly nav: NavBar;
  readonly searchBox: Locator;
  readonly searchButton: Locator;
  readonly sortSelect: Locator;
  readonly productNames: Locator;
  readonly productPrices: Locator;

  constructor(private readonly page: Page) {
    this.nav = new NavBar(page);
    this.searchBox = page.getByTestId('search-query');
    this.searchButton = page.getByTestId('search-submit');
    this.sortSelect = page.getByTestId('sort');
    this.productNames = page.getByTestId('product-name');
    this.productPrices = page.getByTestId('product-price');
  }

  async open(): Promise<void> {
    await this.page.goto('/');
  }

  async search(term: string): Promise<void> {
    await this.searchBox.fill(term);
    await this.searchButton.click();
  }

  /** Opens the first product card in the current results. */
  async openFirstProduct(): Promise<void> {
    await this.productNames.first().click();
  }

  /** Opens the card with this exact name. Safer than "first card": it auto-waits for the
   *  filtered list instead of clicking a stale, unfiltered one. */
  async openProduct(name: string): Promise<void> {
    // Whole-name match (hasText alone is a substring match, so "Pliers" would also hit
    // "Combination Pliers"). An optional ECO badge may follow the name.
    const escaped = name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const exact = new RegExp(`^\\s*${escaped}\\s*(ECO)?\\s*$`);
    await this.productNames.filter({ hasText: exact }).first().click();
  }

  async prices(): Promise<number[]> {
    const texts = await this.productPrices.allTextContents();
    return texts.map((t) => Number(t.replace(/[^0-9.]/g, '')));
  }
}
