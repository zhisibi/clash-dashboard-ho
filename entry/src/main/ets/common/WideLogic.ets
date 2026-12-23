// 1.5.11: tablet / PC wide layout + hardware keyboard shortcuts (pure logic, unit-tested
// in scripts/test-logic.mjs). Wide = window at least WIDE_MIN vp: navigation moves from the
// floating bottom bar to a right-hand vertical rail and the content column is capped so
// cards do not stretch across a tablet / PC window. Narrow windows keep the phone layout.

/** Window width (vp) at/above which the wide layout applies */
export const WIDE_MIN: number = 840;
/** Right navigation rail width (vp) in wide layout */
export const RAIL_W: number = 96;
/** Content column cap (vp) in wide layout; wider windows centre the column */
export const CONTENT_MAX: number = 1024;

export function isWide(rootW: number): boolean {
  return rootW >= WIDE_MIN;
}

/** Content column width for a window width (full width when narrow or not measured yet) */
export function contentWidth(rootW: number): number {
  if (!isWide(rootW)) {
    return rootW;
  }
  return Math.min(rootW - RAIL_W, CONTENT_MAX);
}

/**
 * Hardware keyboard shortcut mapping. Key codes are the platform values
 * (digits 2001..2009 = 1..9, Tab 2049, F 2022, Esc 2070).
 * Returns 'tab0'..'tab5' (bar position), 'next', 'prev', 'search', 'esc', or ''.
 */
export function shortcutAction(keyCode: number, ctrl: boolean, shift: boolean): string {
  if (keyCode === 2070) {
    return 'esc';
  }
  if (!ctrl) {
    return '';
  }
  if (keyCode >= 2001 && keyCode <= 2006) {
    return 'tab' + (keyCode - 2001);
  }
  if (keyCode === 2049) {
    return shift ? 'prev' : 'next';
  }
  if (keyCode === 2022) {
    return 'search';
  }
  return '';
}
