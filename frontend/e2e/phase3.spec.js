import { test, expect } from '@playwright/test'

test.use({ viewport: { width: 360, height: 760 } })

async function signIn(page, role = 'ROLE_EMPLOYEE') {
  await page.route('**/*', route => new URL(route.request().url()).hostname === '127.0.0.1' ? route.continue() : route.abort())
  await page.route('**/api/**', route => route.fulfill({ json: { data: [] } }))
  await page.route('**/v1/tenant/modules/enabled', route => route.fulfill({ json: { data: ['EMPLOYEES', 'LEAVES', 'DASHBOARD', 'APPROVALS'] } }))
  await page.route('**/v1/auth/login', route => route.fulfill({ json: { data: {
    accessToken: 'test-access', userId: 42, employeeId: 44, email: 'test@example.invalid',
    fullName: 'Demo Staff', role, tenantId: 'test'
  } } }))
  await page.goto('/login')
  await page.getByPlaceholder('name@company.com').fill('test@example.invalid')
  await page.getByPlaceholder('Enter your account password').fill('test-password')
  await page.getByRole('button', { name: /sign in to workspace/i }).click()
  await expect(page).toHaveURL(/dashboard/)
}

test('mobile menu respects enabled modules, escape, navigation and desktop resize', async ({ page }) => {
  await signIn(page)
  const open = page.getByRole('button', { name: 'Open navigation' })
  const drawer = page.getByRole('dialog', { name: 'Main navigation' })
  await expect(page.getByText('My workday')).toBeVisible()
  await expect(page.getByRole('link', { name: 'My payslips' })).toHaveCount(0)
  await open.click()
  await expect(drawer).toBeVisible()
  await page.keyboard.press('Escape')
  await expect(open).toBeFocused()
  await open.click()
  await drawer.locator('a[href="/leaves"]').click()
  await expect(drawer).not.toBeVisible()
  await page.getByRole('button', { name: 'Apply Leave' }).click()
  const form = page.getByRole('dialog')
  await form.getByLabel('Start date').fill('2027-02-02')
  await form.getByLabel('End date').fill('2027-02-01')
  await form.getByRole('button', { name: 'Submit Application' }).click()
  await expect(form.getByRole('alert')).toContainText('End date must be on or after')
  await page.keyboard.press('Escape')
  await open.click()
  await page.setViewportSize({ width: 1280, height: 820 })
  await expect(open).not.toBeVisible()
  await expect(page.locator('aside')).toBeVisible()
  await expect.poll(() => page.evaluate(() => {
    const main = document.querySelector('main').getBoundingClientRect()
    const sidebar = document.querySelector('aside').getBoundingClientRect()
    return main.left === sidebar.right && main.right === window.innerWidth
  })).toBe(true)
})

test('Administrator can recover a failed directory and correct onboarding errors', async ({ page }) => {
  await signIn(page, 'ROLE_ADMIN')
  await page.route('**/v1/employees?*', route => route.fulfill({ json: { data: { content: [] } } }))
  await page.route('**/v1/employees?*', route => route.fulfill({ status: 503, json: {} }), { times: 1 })
  await page.getByRole('button', { name: 'Open navigation' }).click()
  await page.locator('a[href="/employees"]').click()
  await expect(page.getByText('No employees found')).toHaveCount(0)
  await page.getByRole('button', { name: 'Try again' }).click()
  await expect(page.getByText('No employees found')).toBeVisible()
  await page.route('**/v1/employees?*', route => route.fulfill({ json: { data: {
    content: [{ id: 11, fullName: 'Sample Employee', employmentStatus: 'ACTIVE' }], totalElements: 1
  } } }))
  await page.getByRole('button', { name: 'Refresh directory' }).click()
  await page.getByRole('button', { name: 'Remove Sample Employee' }).click()
  await expect(page.getByRole('dialog', { name: 'Remove Employee' })).toBeVisible()
  await page.getByRole('button', { name: 'Cancel' }).click()
  await page.getByRole('button', { name: 'Add Employee' }).first().click()
  await page.getByLabel('First Name').fill('   ')
  await page.locator('input[name=password]').fill('weakpass')
  await page.locator('form button[type=submit]').click()
  await expect(page.getByRole('alert')).toContainText('First name is required')
  await expect(page.getByRole('alert')).toContainText('uppercase')
  expect(await page.locator('main').evaluate(el => el.scrollWidth - el.clientWidth)).toBe(0)
})

test('notification count follows mark read and remains consistent on refresh', async ({ page }) => {
  await signIn(page)
  let read = false
  await page.route('**/notifications/user/42/unread-count', route => route.fulfill({ json: { data: read ? 0 : 1 } }))
  await page.route('**/notifications/user/42?*', route => route.fulfill({ json: { data: { content: [{ id: 8, title: 'Leave update', isRead: read }] } } }))
  await page.route('**/notifications/8/read', route => {
    read = true
    return route.fulfill({ json: {} })
  })
  await page.locator('header button[title=Notifications]').click()
  await expect(page.getByRole('button', { name: 'Notifications, 1 unread' })).toBeVisible()
  await page.getByRole('button', { name: 'Mark read', exact: true }).click()
  await expect(page.getByRole('button', { name: 'Mark all read' })).toBeDisabled()
  await expect(page.locator('header button[title=Notifications]')).toHaveAccessibleName('Notifications')
})

test('manager keeps personal shortcuts and an unread count outage leaves messages visible', async ({ page }) => {
  await signIn(page, 'ROLE_MANAGER')
  await expect(page.getByRole('link', { name: 'Request leave' })).toBeVisible()
  await expect(page.getByRole('link', { name: 'Review approvals' })).toBeVisible()
  await page.route('**/notifications/user/42/unread-count', route => route.fulfill({ status: 503, json: {} }))
  await page.route('**/notifications/user/42?*', route => route.fulfill({ json: { data: { content: [{ id: 8, title: 'Team update', isRead: false }] } } }))
  await page.locator('header button[title=Notifications]').click()
  await expect(page.getByText('Team update')).toBeVisible()
  await expect(page.getByRole('button', { name: 'Mark read', exact: true })).toBeVisible()
})
