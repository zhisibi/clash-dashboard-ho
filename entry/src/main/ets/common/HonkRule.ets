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
