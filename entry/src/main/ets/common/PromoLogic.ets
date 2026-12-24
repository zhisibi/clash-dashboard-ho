/**
 * Pure timing rules for the one-time MimiSSH recommendation popup (1.5.16).
 * No imports on purpose: Node-tested in scripts/test-logic.mjs.
 *
 * The popup may appear once, on the Overview page, only after the app has been
 * installed/upgraded for at least 3 days AND launched at least 3 times. The
 * first launch never shows it (age is 0 then). Once the user closes it or taps
 * any of its buttons it is done forever (persisted by MimiSshPromo).
 */

/** Minimum age since first launch of this version line before the popup may show */
export const PROMO_MIN_AGE_MS: number = 3 * 24 * 60 * 60 * 1000;
/** Minimum number of launches (including the current one) before it may show */
export const PROMO_MIN_LAUNCHES: number = 3;

/**
 * Whether the one-time popup is due.
 * firstSeenMs: when this install first ran (0 = not recorded yet);
 * launches: launch count including the current launch;
 * done: already shown and closed/acted on; nowMs: current time.
 */
export function promoDue(firstSeenMs: number, launches: number, done: boolean, nowMs: number): boolean {
  if (done || firstSeenMs <= 0) {
    return false;
  }
  if (launches < PROMO_MIN_LAUNCHES) {
    return false;
  }
  return nowMs - firstSeenMs >= PROMO_MIN_AGE_MS;
}
