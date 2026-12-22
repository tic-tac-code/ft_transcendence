import { expect, test } from '@playwright/test';

test('sends a live message from one tab to another', async ({ context }) => {
  const ana = await context.newPage();
  const bob = await context.newPage();
  await ana.goto('/live-test');
  await bob.goto('/live-test');
  await expect(ana.getByText('Connected', { exact: true })).toBeVisible();
  await expect(bob.getByText('Connected', { exact: true })).toBeVisible();

  const text = `hello ${Date.now()}`;
  await ana.getByLabel('Message').fill(text);
  await ana.getByRole('button', { name: 'Send' }).click();

  await expect(bob.getByText(text)).toBeVisible();
});

test('reconnects by itself after losing the connection', async ({ context, page }) => {
  await page.goto('/live-test');
  await expect(page.getByText('Connected', { exact: true })).toBeVisible();

  await context.setOffline(true);
  await expect(page.getByText('Not connected')).toBeVisible({ timeout: 15_000 });

  await context.setOffline(false);
  await expect(page.getByText('Connected', { exact: true })).toBeVisible({ timeout: 15_000 });
});
