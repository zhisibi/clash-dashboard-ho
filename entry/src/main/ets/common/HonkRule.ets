/**
 * 1.5.25: build a honk routing rule condition from a live connection —
 * the web panel's "new rule from connection" bases. Pure logic, unit
 * tested in scripts/test-logic.mjs.
 */

export class RuleBasis {
  /** 'domain' | 'dip' | 'sip' | 'pname' | 'dport' */
  kind: string = '';
  /** dae condition text, e.g. dip(36.142.30.40/32) */
  condition: string = '';

  constructor(kind: string, condition: string) {
    this.kind = kind;
    this.condition = condition;
  }
}

function isIp(s: string): boolean {
  if (s.indexOf(':') >= 0) {
    return true;
  }
  return /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/.test(s);
}

function cidr(ip: string): string {
  return ip + (ip.indexOf(':') >= 0 ? '/128' : '/32');
}

function cleanName(s: string): string {
  // process names go in bare; strip anything that would break the syntax
  return s.replace(/[^A-Za-z0-9._-]/g, '');
}

/**
 * Bases available for a connection, web order: full domain, domain
 * suffix, domain keyword, target IP, source IP. Only bases with real
 * values appear.
 */
/** Basis kinds offered when creating a rule by hand (rules-page menu). */
export const MANUAL_RULE_KINDS: string[] =
  ['domain_full', 'domain_suffix', 'domain_keyword', 'dip', 'sip'];

function isIpv4(s: string): boolean {
  const parts = s.split('.');
  if (parts.length !== 4) {
    return false;
  }
  for (const p of parts) {
    if (!/^[0-9]{1,3}$/.test(p) || parseInt(p) > 255) {
      return false;
    }
  }
  return true;
}

function isIpv6(s: string): boolean {
  return s.indexOf(':') >= 0 && /^[0-9A-Fa-f:]+$/.test(s) && s.indexOf(':::') < 0;
}

/**
 * 1.5.26: condition for a hand-typed rule (rules-page menu entry, no
 * connection to derive from). Returns '' when the value is empty or does
 * not fit the chosen basis kind, so the dialog can keep Apply disabled.
 * Domains: scheme/path and a leading "*." are stripped, lowercased.
 * IPs: optional CIDR kept, bare IPs get /32 or /128.
 */
export function manualRuleCondition(kind: string, raw: string): string {
  let v = raw.trim();
  if (v === '') {
    return '';
  }
  if (kind === 'dip' || kind === 'sip') {
    const slash = v.indexOf('/');
    let ip = v;
    let prefix = -1;
    if (slash >= 0) {
      ip = v.substring(0, slash);
      const p = v.substring(slash + 1);
      if (!/^[0-9]{1,3}$/.test(p)) {
        return '';
      }
      prefix = parseInt(p);
    }
    if (isIpv4(ip)) {
      if (prefix > 32) {
        return '';
      }
      return kind + '(' + ip + '/' + (prefix >= 0 ? prefix : 32) + ')';
    }
    if (isIpv6(ip)) {
      if (prefix > 128) {
        return '';
      }
      return kind + '(' + ip + '/' + (prefix >= 0 ? prefix : 128) + ')';
    }
    return '';
  }
  // domain kinds
  v = v.toLowerCase();
  const scheme = v.indexOf('://');
  if (scheme >= 0) {
    v = v.substring(scheme + 3);
  }
  const cut = v.search(/[\/?#:\s]/);
  if (cut >= 0) {
    v = v.substring(0, cut);
  }
  if (v.startsWith('*.')) {
    v = v.substring(2);
  }
  if (v.startsWith('.')) {
    v = v.substring(1);
  }
  if (v.endsWith('.')) {
    v = v.substring(0, v.length - 1);
  }
  if (v === '' || isIpv4(v) || !/^[a-z0-9._-]+$/.test(v)) {
    return '';
  }
  if (kind === 'domain_full') {
    return 'domain(full: ' + v + ')';
  }
  if (kind === 'domain_suffix') {
    return 'domain(suffix: ' + v + ')';
  }
  if (kind === 'domain_keyword') {
    return 'domain(keyword: ' + v + ')';
  }
  return '';
}

export function ruleBases(host: string, dstIp: string, srcIp: string,
  process: string, dstPort: string): RuleBasis[] {
  const out: RuleBasis[] = [];
  const h = host.trim();
  if (h !== '' && !isIp(h)) {
    out.push(new RuleBasis('domain_full', 'domain(full: ' + h + ')'));
    out.push(new RuleBasis('domain_suffix', 'domain(suffix: ' + h + ')'));
    const labels = h.split('.').filter((x: string) => x !== '');
    const kw = labels.length >= 2 ? labels[labels.length - 2] : h;
    out.push(new RuleBasis('domain_keyword', 'domain(keyword: ' + kw + ')'));
  }
  if (dstIp.trim() !== '') {
    out.push(new RuleBasis('dip', 'dip(' + cidr(dstIp.trim()) + ')'));
  }
  if (srcIp.trim() !== '') {
    out.push(new RuleBasis('sip', 'sip(' + cidr(srcIp.trim()) + ')'));
  }
  return out;
}
