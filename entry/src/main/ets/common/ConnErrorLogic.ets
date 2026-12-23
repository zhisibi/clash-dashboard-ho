/**
 * Pure connection-error classification (1.5.13): turns low-level network/HTTP
 * failures into a small set of kinds the UI can explain in plain language.
 * The raw message is kept separately as expandable detail, never shown raw.
 * Kinds: auth | unreachable | timeout | dns | cleartext | http | unknown
 */
export function classifyConnError(code: number, httpCode: number, message: string): string {
  if (httpCode === 401 || httpCode === 403) {
    return 'auth';
  }
  // NetworkKit http codes; Remote Communication Kit mirrors them as 10079000xx
  if (code === 2300007 || code === 1007900007) {
    return 'unreachable';
  }
  if (code === 2300028 || code === 1007900028) {
    return 'timeout';
  }
  if (code === 2300006 || code === 1007900006) {
    return 'dns';
  }
  if (code === 2300997 || code === 1007900201) {
    return 'cleartext';
  }
  const m = message.toLowerCase();
  if (m.indexOf('cleartext') >= 0 || m.indexOf('明文') >= 0) {
    return 'cleartext';
  }
  if (m.indexOf('timed out') >= 0 || m.indexOf('timeout') >= 0 || m.indexOf('超时') >= 0) {
    return 'timeout';
  }
  if (m.indexOf('resolve') >= 0 || m.indexOf('no address associated') >= 0 ||
    m.indexOf('name or service not known') >= 0 || m.indexOf('unknown host') >= 0) {
    return 'dns';
  }
  if (m.indexOf('failed to connect') >= 0 || m.indexOf('connection refused') >= 0 ||
    m.indexOf('connect failed') >= 0 || m.indexOf('unreachable') >= 0 ||
    m.indexOf('connection reset') >= 0 || m.indexOf('broken pipe') >= 0 ||
    m.indexOf('network is unreachable') >= 0 || m.indexOf('econnrefused') >= 0) {
    return 'unreachable';
  }
  if (m.indexOf('unauthorized') >= 0 || m.indexOf('401') >= 0) {
    return 'auth';
  }
  if (httpCode > 0) {
    return 'http';
  }
  return 'unknown';
}

/** i18n key of the plain-language explanation for a kind */
export function connReasonKey(kind: string): string {
  switch (kind) {
    case 'auth':
      return 'conn_reason_auth';
    case 'unreachable':
      return 'conn_reason_unreachable';
    case 'timeout':
      return 'conn_reason_timeout';
    case 'dns':
      return 'conn_reason_dns';
    case 'cleartext':
      return 'conn_reason_cleartext';
    case 'http':
      return 'conn_reason_http';
    default:
      return 'conn_reason_unknown';
  }
}
