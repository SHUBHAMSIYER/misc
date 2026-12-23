import type { APIRequestContext, APIResponse } from '@playwright/test';

export interface Product {
  id: string;
  name: string;
  price: number;
  in_stock: boolean;
  is_eco_friendly: boolean;
  category: { id: string; name: string; slug: string };
  brand: { id: string; name: string };
}

export interface ProductPage {
  current_page: number;
  data: Product[];
  from: number | null;
  last_page: number;
  per_page: number;
  to: number | null;
  total: number;
}

export class ProductsApi {
  constructor(private readonly request: APIRequestContext) {}

  list(params: Record<string, string | number> = {}): Promise<APIResponse> {
    return this.request.get('/products', { params });
  }

  get(id: string): Promise<APIResponse> {
    return this.request.get(`/products/${id}`);
  }

  search(q: string): Promise<APIResponse> {
    return this.request.get('/products/search', { params: { q } });
  }
}
