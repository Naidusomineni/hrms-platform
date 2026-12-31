import { test, expect } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  await page.route('**/*', route => {
    const url = new URL(route.request().url())
    return url.hostname === '127.0.0.1' ? route.continue() : route.abort()
  })
  await page.route('**/api/**', route => route.fulfill({ json: { data: [] } }))
  await page.route('**/v1/auth/login', route => route.fulfill({ json: { data: {
    accessToken: 'test-access', userId: 1, email: 'staff@example.test',
    fullName: 'Test Staff', role: 'ROLE_EMPLOYEE', tenantId: 'test'
  } } }))
  await page.goto('/login')
})

const submit = page => page.getByRole('button', { name: /sign in to workspace/i }).click()

test('login validates required fields and hides demo accounts', async ({ page }) => {
  await expect(page.getByRole('heading', { name: 'Sign In' })).toBeVisible()
  await expect(page.getByText('Quick Role Switcher')).toHaveCount(0)
  await submit(page)
  await expect(page.getByText('Work email is required')).toBeVisible()
  await expect(page.getByText(/password must be at least 6/i)).toBeVisible()
})

async function login(page) {
  await page.getByPlaceholder('name@company.com').fill('staff@example.test')
  await page.getByPlaceholder('Enter your account password').fill('test-password')
  await submit(page)
  await expect(page).toHaveURL(/dashboard|profile/)
  await expect(page.getByText('Sign Out', { exact: true }).first()).toBeVisible()
}

for (const status of [200, 401]) {
  test('logout clears credentials without refresh on HTTP ' + status, async ({ page }) => {
    const calls = []
    await page.route('**/v1/auth/refresh', route => {
      calls.push('refresh')
      return route.fulfill({ status: 401, json: {} })
    })
    await page.route('**/v1/auth/logout', route => {
      calls.push(route.request().headers().authorization)
      return route.fulfill({ status, json: {} })
    })
    await login(page)
    await page.getByText('Sign Out', { exact: true }).first().click()
    await expect(page).toHaveURL(/login/)
    await page.reload()
    expect(calls).toEqual(['Bearer test-access'])
    expect(await page.evaluate(() => ['accessToken', 'refreshToken', 'hrms_user', 'tenant_id']
      .map(key => localStorage.getItem(key)))).toEqual([null, null, null, null])
  })
}

test('expired refresh ends the session without a retry loop', async ({ page }) => {
  await login(page)
  let attempts = 0
  await page.route('**/v1/auth/refresh', route => {
    attempts++
    return route.fulfill({ status: 401, json: {} })
  })
  await page.route('**/v1/tenants/current', route => route.fulfill({ status: 401, json: {} }))
  await page.reload()
  await expect(page).toHaveURL(/login/)
  expect(attempts).toBe(1)
  expect(await page.evaluate(() => localStorage.getItem('accessToken'))).toBeNull()
})
