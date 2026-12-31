import { defineConfig, devices } from '@playwright/test'

const port = Number(process.env.PLAYWRIGHT_PORT || 14175)
const baseURL = 'http://127.0.0.1:' + port

export default defineConfig({
  testDir: './e2e',
  timeout: 30000,
  expect: {
    timeout: 5000
  },
  retries: process.env.CI ? 1 : 0,
  use: {
    actionTimeout: 10000,
    navigationTimeout: 20000,
    baseURL,
    trace: 'on-first-retry'
  },
  webServer: {
    command: 'npm run build && npm run preview -- --host 127.0.0.1 --strictPort --port ' + port,
    env: { VITE_DISABLE_SSL: 'true' },
    url: baseURL,
    reuseExistingServer: false,
    timeout: 300000
  },
  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'], channel: process.env.PLAYWRIGHT_CHANNEL || undefined }
    }
  ],
  reporter: process.env.CI ? [['list'], ['junit', { outputFile: 'playwright-report/results.xml' }]] : 'list'
})
