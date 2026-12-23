import type { APIRequestContext, APIResponse } from '@playwright/test';

// All favorites endpoints need a bearer token.
export class FavoritesApi {
  constructor(private readonly request: APIRequestContext) {}

  private auth(token?: string): Record<string, string> {
    return token ? { Authorization: `Bearer ${token}` } : {};
  }

  add(productId: string, token?: string): Promise<APIResponse> {
    return this.request.post('/favorites', { data: { product_id: productId }, headers: this.auth(token) });
  }

  list(token?: string): Promise<APIResponse> {
    return this.request.get('/favorites', { headers: this.auth(token) });
  }

  remove(favoriteId: string, token?: string): Promise<APIResponse> {
    return this.request.delete(`/favorites/${favoriteId}`, { headers: this.auth(token) });
  }
}

