import type { APIRequestContext, APIResponse } from '@playwright/test';
import type { NewUser } from '../data/userFactory';

// Thin wrapper over the /users endpoints. Returns the raw response so each test
// decides what status it expects (happy path AND negative path use the same method).
export class UsersApi {
  constructor(private readonly request: APIRequestContext) {}

  register(user: Partial<NewUser> | Record<string, unknown>): Promise<APIResponse> {
    return this.request.post('/users/register', { data: user });
  }

  login(email: string, password: string): Promise<APIResponse> {
    return this.request.post('/users/login', { data: { email, password } });
  }

  me(token?: string): Promise<APIResponse> {
    return this.request.get('/users/me', {
      headers: token ? { Authorization: `Bearer ${token}` } : {},
    });
  }
}
