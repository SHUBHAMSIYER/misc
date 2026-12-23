// Single source of truth for environment-specific values.
// Override any of these with environment variables (CI, local .env, shell).
// Example (PowerShell):  $env:UI_URL = "https://with-bugs.practicesoftwaretesting.com"

export const env = {
  uiUrl: process.env.UI_URL ?? 'https://practicesoftwaretesting.com',
  apiUrl: process.env.API_URL ?? 'https://api.practicesoftwaretesting.com',
  isCI: !!process.env.CI,
} as const;
