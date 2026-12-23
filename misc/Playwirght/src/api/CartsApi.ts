import type { APIRequestContext, APIResponse } from '@playwright/test';

export interface CartItem {
  id: string;
  quantity: number;
  product_id: string;
  product: { id: string; name: string; price: number };
}

export interface Cart {
  id: string;
  cart_items: CartItem[];
}

// Carts are anonymous in this API: no token needed.
export class CartsApi {
  constructor(private readonly request: APIRequestContext) {}

  create(): Promise<APIResponse> {
    return this.request.post('/carts');
  }

  get(cartId: string): Promise<APIResponse> {
    return this.request.get(`/carts/${cartId}`);
  }

  addItem(cartId: string, productId: string, quantity: number): Promise<APIResponse> {
    return this.request.post(`/carts/${cartId}`, { data: { product_id: productId, quantity } });
  }

  updateQuantity(cartId: string, productId: string, quantity: number): Promise<APIResponse> {
    return this.request.put(`/carts/${cartId}/product/quantity`, {
      data: { product_id: productId, quantity },
    });
  }

  removeProduct(cartId: string, productId: string): Promise<APIResponse> {
    return this.request.delete(`/carts/${cartId}/product/${productId}`);
  }
}
