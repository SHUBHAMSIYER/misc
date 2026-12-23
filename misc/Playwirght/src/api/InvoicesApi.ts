import type { APIRequestContext, APIResponse } from '@playwright/test';

export type PaymentMethod =
  | 'bank-transfer'
  | 'cash-on-delivery'
  | 'credit-card'
  | 'buy-now-pay-later'
  | 'gift-card';

export interface BillingAddress {
  billing_street: string;
  billing_city: string;
  billing_state: string;
  billing_country: string;
  billing_postal_code: string;
}

export interface InvoiceRequest extends BillingAddress {
  payment_method: PaymentMethod | string;
  payment_details: Record<string, unknown>;
  cart_id: string;
}

export class InvoicesApi {
  constructor(private readonly request: APIRequestContext) {}

  private auth(token?: string): Record<string, string> {
    return token ? { Authorization: `Bearer ${token}` } : {};
  }

  create(invoice: Partial<InvoiceRequest>, token?: string): Promise<APIResponse> {
    return this.request.post('/invoices', { data: invoice, headers: this.auth(token) });
  }

  get(invoiceId: string, token?: string): Promise<APIResponse> {
    return this.request.get(`/invoices/${invoiceId}`, { headers: this.auth(token) });
  }

  list(token?: string): Promise<APIResponse> {
    return this.request.get('/invoices', { headers: this.auth(token) });
  }

  // The checkout address must come from this lookup: the invoice endpoint validates
  // city/state against the country and postcode.
  lookupPostcode(country: string, postcode: string, houseNumber: string): Promise<APIResponse> {
    return this.request.get('/postcode-lookup', {
      params: { country, postcode, house_number: houseNumber },
    });
  }
}

