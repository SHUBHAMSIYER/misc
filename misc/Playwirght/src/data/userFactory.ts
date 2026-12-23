import { randomUUID } from 'node:crypto';

export interface NewUser {
  first_name: string;
  last_name: string;
  email: string;
  password: string;
  dob: string;
  phone: string;
  address: {
    street: string;
    house_number: string;
    city: string;
    state: string;
    country: string;
    postal_code: string;
  };
}

// Random strong password. The API rejects passwords found in public data leaks
// (even the Swagger example "SuperSecure@123"), so a fixed password is not an option.
export function strongPassword(): string {
  return `Zq!${randomUUID().replace(/-/g, '').slice(0, 10)}#7Kx`;
}

// Builds a unique, valid user. Overrides let a test break exactly one field.
export function buildUser(overrides: Partial<NewUser> = {}): NewUser {
  const unique = randomUUID().replace(/-/g, '').slice(0, 10);
  return {
    first_name: 'Auto',
    last_name: 'Tester',
    email: `auto.${unique}@example.com`,
    password: strongPassword(),
    dob: '1990-01-01',
    phone: '0987654321',
    address: {
      street: 'Street 1',
      house_number: '12',
      city: 'City',
      state: 'State',
      country: 'NL',
      postal_code: '1234AA',
    },
    ...overrides,
  };
}
