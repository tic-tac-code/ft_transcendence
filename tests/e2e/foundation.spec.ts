import AxeBuilder from '@axe-core/playwright';
import { expect, test } from '@playwright/test';

// Any console warning/error or uncaught exception fails the test.
test.beforeEach(({ page }) => {
  page.on('console', (message) => {
    if (['warning', 'error'].includes(message.type())) {
      throw new Error(`Console ${message.type()}: ${message.text()}`);
    }
  });
  page.on('pageerror', (error) => {
    throw error;
  });
});

test('is served over HTTPS and renders the shell', async ({ page }) => {
  const response = await page.goto('/');
  expect(page.url()).toMatch(/^https:/);
  expect(response?.ok()).toBe(true);
  await expect(page.getByRole('heading', { level: 1, name: 'ft_transcendence' })).toBeVisible();
  await expect(page.getByRole('navigation', { name: 'Main' })).toBeVisible();
});

test('is usable with the keyboard', async ({ page }) => {
  await page.goto('/');
  await page.keyboard.press('Tab');
  await expect(page.getByRole('link', { name: 'Skip to main content' })).toBeFocused();
  await page.keyboard.press('Tab');
  await expect(page.getByRole('link', { name: 'Home' })).toBeFocused();
  await page.keyboard.press('Tab');
  await expect(page.getByRole('link', { name: 'About' })).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(page.getByRole('heading', { level: 1, name: 'About' })).toBeVisible();
  await expect(page).toHaveURL(/\/about$/);
});

for (const viewport of [
  { name: 'narrow', width: 375, height: 667 },
  { name: 'wide', width: 1440, height: 900 },
]) {
  test(`lays out without horizontal overflow on a ${viewport.name} viewport`, async ({ page }) => {
    await page.setViewportSize({ width: viewport.width, height: viewport.height });
    await page.goto('/');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(page.getByRole('link', { name: 'About' })).toBeVisible();
    const overflows = await page.evaluate(
      () => document.documentElement.scrollWidth > document.documentElement.clientWidth,
    );
    expect(overflows).toBe(false);
  });
}

for (const route of [
  { path: '/', heading: 'ft_transcendence' },
  { path: '/about', heading: 'About' },
]) {
  test(`has no detectable WCAG 2.1 AA violations on ${route.path}`, async ({ page }) => {
    await page.goto(route.path);
    await expect(page.getByRole('heading', { level: 1, name: route.heading })).toBeVisible();
    const { violations } = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa'])
      .analyze();
    expect(violations.map(({ id, help, nodes }) => ({ id, help, nodes: nodes.length }))).toEqual(
      [],
    );
  });
}

test('serves the API health endpoint through the same origin', async ({ request }) => {
  const response = await request.get('/api/health/live');
  expect(response.status()).toBe(200);
  expect(await response.json()).toEqual({ status: 'ok' });
});
