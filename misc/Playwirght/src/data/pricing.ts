import type { Product } from '../api/ProductsApi';

// BUSINESS RULE (discovered by exploration, not in the spec):
// eco-friendly products are sold 5% below list price at cart/checkout and on the invoice.
// The product list API still reports the undiscounted price.
export const ECO_DISCOUNT_RATE = 0.05;

const round2 = (n: number): number => Math.round(n * 100) / 100;

/** Price a customer actually pays for one unit. */
export function expectedUnitPrice(product: Product): number {
  return round2(product.is_eco_friendly ? product.price * (1 - ECO_DISCOUNT_RATE) : product.price);
}

/** Total a customer actually pays for `quantity` units. */
export function expectedLineTotal(product: Product, quantity: number): number {
  const factor = product.is_eco_friendly ? 1 - ECO_DISCOUNT_RATE : 1;
  return round2(product.price * quantity * factor);
}
