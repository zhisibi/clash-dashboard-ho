// Unit tests for the pure ArkTS logic (common/MotionLogic.ets, common/ReviewLogic.ets, common/Sanitize.ets) under Node's type stripping.
// Usage: node scripts/test-logic.mjs        (Node >= 22.18; copies the .ets files to a temp dir as .ts)
import fs from 'fs';
import os from 'os';
import path from 'path';
import { pathToFileURL } from 'url';

const root = path.join(path.dirname(new URL(import.meta.url).pathname), '..');
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'mimipanel-logic-'));
for (const f of ['MotionLogic', 'ReviewLogic', 'Sanitize', 'DaeMode', 'WideLogic', 'Models', 'ConnErrorLogic', 'PromoLogic', 'HonkRule']) {
  fs.copyFileSync(path.join(root, 'entry/src/main/ets/common', f + '.ets'), path.join(tmp, f + '.ts'));
}
const mot = await import(pathToFileURL(path.join(tmp, 'MotionLogic.ts')).href);
const rev = await import(pathToFileURL(path.join(tmp, 'ReviewLogic.ts')).href);
const san = await import(pathToFileURL(path.join(tmp, 'Sanitize.ts')).href);
const dae = await import(pathToFileURL(path.join(tmp, 'DaeMode.ts')).href);
const wide = await import(pathToFileURL(path.join(tmp, 'WideLogic.ts')).href);
const mod = await import(pathToFileURL(path.join(tmp, 'Models.ts')).href);
const cerr = await import(pathToFileURL(path.join(tmp, 'ConnErrorLogic.ts')).href);
const promo = await import(pathToFileURL(path.join(tmp, 'PromoLogic.ts')).href);
const hrule = await import(pathToFileURL(path.join(tmp, 'HonkRule.ts')).href);
let failed = 0, passed = 0;
const eq = (name, got, want) => {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  ok ? passed++ : failed++;
  console.log((ok ? 'ok   ' : 'FAIL ') + name + (ok ? '' : `\n     got  ${JSON.stringify(got)}\n     want ${JSON.stringify(want)}`));
};

// ---- motion
eq('parseScale empty', mot.parseScale(''), 1);
eq('parseScale zero', mot.parseScale('0'), 0);
eq('parseScale half', mot.parseScale('0.5'), 0.5);
eq('parseScale junk', mot.parseScale('x'), 1);
eq('parseScale null', mot.parseScale(null), 1);
eq('motionOn user off', mot.motionOn(false, '1', '1'), false);
eq('motionOn scale 0', mot.motionOn(true, '0', '1'), false);
eq('motionOn ok', mot.motionOn(true, '1', '0.5'), true);
eq('motionMs off', mot.motionMs(300, false), 0);
eq('motionMs on', mot.motionMs(300, true), 300);
eq('list anim small', mot.animateListChange(10, 11, true), true);
eq('list anim big jump', mot.animateListChange(10, 20, true), false);
eq('list anim long list', mot.animateListChange(500, 501, true), false);
eq('list anim off', mot.animateListChange(10, 11, false), false);

// ---- review
const DAY = 24 * 60 * 60 * 1000;
const T0 = 1700000000000;
const fresh = () => new rev.ReviewData();
eq('fresh blocked by age/launches/successes', rev.reviewBlockers(fresh(), T0, false), ['age', 'launches', 'successes']);
eq('busy blocks', rev.reviewBlockers(fresh(), T0, true).includes('busy'), true);

const d = fresh();
eq('first launch flagged', rev.reviewRecordLaunch(d, T0), true);
eq('second launch not first', rev.reviewRecordLaunch(d, T0), false);
for (let i = 0; i < 3; i++) rev.reviewRecordLaunch(d, T0);
for (let i = 0; i < 3; i++) rev.reviewRecordSuccess(d);
eq('not yet: age', rev.reviewShouldShow(d, T0 + 2 * DAY, false), false);
eq('eligible at 3 days', rev.reviewShouldShow(d, T0 + 3 * DAY, false), true);
eq('busy still blocks when eligible', rev.reviewShouldShow(d, T0 + 3 * DAY, true), false);

rev.reviewRecordShown(d, T0 + 3 * DAY);
eq('interval blocks re-show', rev.reviewBlockers(d, T0 + 30 * DAY, false), ['interval']);
eq('later snoozes', (() => { const x = fresh(); Object.assign(x, d); rev.reviewChooseLater(x, T0 + 3 * DAY); return x.snoozeUntil; })(), T0 + 63 * DAY);
eq('interval passes at 90d', rev.reviewShouldShow(d, T0 + 93 * DAY, false), true);
rev.reviewRecordShown(d, T0 + 93 * DAY);
rev.reviewRecordShown(d, T0 + 183 * DAY);
eq('max shows blocks', rev.reviewBlockers(d, T0 + 400 * DAY, false), ['max-shows']);

const r = fresh(); Object.assign(r, d); rev.reviewChooseRate(r);
eq('rated blocks forever', rev.reviewBlockers(r, T0 + 999 * DAY, false).includes('life-done'), true);
const n = fresh(); rev.reviewChooseNever(n);
eq('never blocks forever', rev.reviewBlockers(n, T0 + 999 * DAY, false).includes('life-never'), true);

// ---- crash-log sanitize (1.4.19): secrets out, stack readability intact
const sanIn = [
  'GET http://192.168.1.1:9090/proxies failed',
  'Authorization: Bearer abc123',
  'reload path?secret=xyz&x=1 token via https://example.com/a?token=zzz',
  'connect 10.0.0.2:8080 timeout, v6 [::ffff:192.168.0.1]:9090 down',
  'at com.example.Foo.bar(Foo.ets:123)',
  'app 1.4.18 os 2026-11-13 20:54:13',
].join('\n');
const sanOut = san.sanitizeCrashText(sanIn);
eq('sanitize url gone', sanOut.includes('<url>'), true);
eq('sanitize no raw ip', /192\.168|10\.0\.0\.2/.test(sanOut), false);
eq('sanitize no bearer value', sanOut.includes('abc123'), false);
eq('sanitize no secret value', sanOut.includes('xyz'), false);
eq('sanitize no token value', sanOut.includes('zzz'), false);
eq('sanitize stack line intact', sanOut.includes('com.example.Foo.bar(Foo.ets:123)'), true);
eq('sanitize version intact', sanOut.includes('1.4.18'), true);
eq('sanitize timestamp intact', sanOut.includes('2026-11-13 20:54:13'), true);
eq('sanitize ip exact', san.sanitizeCrashText('ping 192.168.1.1:9090 ok'), 'ping *** ok');
eq('sanitize auth exact', san.sanitizeCrashText('Authorization: Bearer abc123'), 'Authorization: *** ***');
eq('sanitize query exact', san.sanitizeCrashText('a?secret=xyz&b=2'), 'a?secret=***&b=2');

// ---- dae outbound mode (config catch-all surgery)
const daeBase = "global {\n  note: 'a{b}'\n}\nrouting {\n  dip(geoip:private) -> direct (must)\n  domain(suffix: cn) -> direct\n  fallback: proxy\n}\n";
eq('dae read none', dae.readModeTarget(daeBase), '');
const daeW = dae.writeModeTarget(daeBase, 'shoudongxuanze');
eq('dae write ok', daeW.ok, true);
eq('dae write placement', daeW.text,
  "global {\n  note: 'a{b}'\n}\nrouting {\n  dip(geoip:private) -> direct (must)\n  l4proto(tcp, udp) -> shoudongxuanze # mimipanel: outbound mode\n  domain(suffix: cn) -> direct\n  fallback: proxy\n}\n");
eq('dae read back', dae.readModeTarget(daeW.text), 'shoudongxuanze');
eq('dae round trip', dae.writeModeTarget(daeW.text, '').text, daeBase);
const daeDoona = daeBase.replace('  fallback: proxy\n', '  l4proto(tcp, udp) -> proxy # doona: outbound mode\n  fallback: proxy\n');
eq('dae read doona line', dae.readModeTarget(daeDoona), 'proxy');
eq('dae doona removed', dae.writeModeTarget(daeDoona, '').text, daeBase);
eq('dae interleaved refused', dae.writeModeTarget(
  'routing {\n  domain(suffix: cn) -> direct\n  dip(geoip:private) -> direct (must)\n}\n', 'proxy').ok, false);
// ---- honk new rule from connection (1.5.25)
const ins1 = new dae.RoutingInsert();
ins1.condition = 'dip(36.142.30.40/32)'; ins1.target = 'proxy';
ins1.position = 'beforeMatched'; ins1.matched = 'domain(suffix: cn)';
eq('rule before matched', dae.insertRoutingRules(daeBase, [ins1]).text,
  "global {\n  note: 'a{b}'\n}\nrouting {\n  dip(geoip:private) -> direct (must)\n  dip(36.142.30.40/32) -> proxy\n  domain(suffix: cn) -> direct\n  fallback: proxy\n}\n");
const ins2 = new dae.RoutingInsert();
ins2.condition = 'domain(suffix: example.com)'; ins2.target = 'AI'; ins2.position = 'bottom';
eq('rule bottom before fallback', dae.insertRoutingRules(daeBase, [ins2]).text.includes(
  '  domain(suffix: example.com) -> AI\n  fallback: proxy'), true);
const ins3 = new dae.RoutingInsert();
ins3.condition = 'dport(443)'; ins3.target = 'block'; ins3.position = 'top';
eq('rule top after must', dae.insertRoutingRules(daeBase, [ins3]).text.includes(
  'direct (must)\n  dport(443) -> block\n  domain'), true);
eq('rule bases', hrule.ruleBases('a.example.com', '1.2.3.4', '192.168.1.2', 'curl', '443').map(b => b.condition),
  ['domain(full: a.example.com)', 'domain(suffix: a.example.com)', 'domain(keyword: example)',
   'dip(1.2.3.4/32)', 'sip(192.168.1.2/32)']);
eq('rule bases ip host', hrule.ruleBases('1.2.3.4', '1.2.3.4', '', '', '').map(b => b.kind), ['dip']);
// must rules interleaved with ordinary ones (1.5.29): no position refuses
const daeMix = "routing {\n  domain(suffix: vps.example) -> direct\n  dip(geoip:private) -> direct (must)\n  domain(suffix: cn) -> direct\n  pname(x) -> 'my group' (must)\n  fallback: proxy\n}\n";
const mixTop = new dae.RoutingInsert();
mixTop.condition = 'domain(keyword: huawei)'; mixTop.target = 'direct'; mixTop.position = 'top';
eq('rule interleaved top ok', dae.insertRoutingRules(daeMix, [mixTop]).ok, true);
eq('rule interleaved top first', dae.insertRoutingRules(daeMix, [mixTop]).text,
  "routing {\n  domain(keyword: huawei) -> direct\n  domain(suffix: vps.example) -> direct\n  dip(geoip:private) -> direct (must)\n  domain(suffix: cn) -> direct\n  pname(x) -> 'my group' (must)\n  fallback: proxy\n}\n");
const mixBottom = new dae.RoutingInsert();
mixBottom.condition = 'domain(keyword: huawei)'; mixBottom.target = 'direct'; mixBottom.position = 'bottom';
eq('rule interleaved bottom', dae.insertRoutingRules(daeMix, [mixBottom]).text.includes(
  '  domain(keyword: huawei) -> direct\n  fallback: proxy'), true);
const mixBefore = new dae.RoutingInsert();
mixBefore.condition = 'dip(1.2.3.4/32)'; mixBefore.target = 'AI';
mixBefore.position = 'beforeMatched'; mixBefore.matched = 'domain(suffix: cn)';
eq('rule interleaved before matched', dae.insertRoutingRules(daeMix, [mixBefore]).text.includes(
  'direct (must)\n  dip(1.2.3.4/32) -> AI\n  domain(suffix: cn)'), true);
const daeLeadMix = "routing {\n  dip(geoip:private) -> direct (must)\n  domain(suffix: cn) -> direct\n  dip(10.0.0.0/8) -> direct (must)\n  fallback: proxy\n}\n";
const leadTop = new dae.RoutingInsert();
leadTop.condition = 'dport(443)'; leadTop.target = 'block'; leadTop.position = 'top';
eq('rule lead must then interleaved top', dae.insertRoutingRules(daeLeadMix, [leadTop]).text.includes(
  'direct (must)\n  dport(443) -> block\n  domain(suffix: cn)'), true);
eq('rule interleaved batch', dae.insertRoutingRules(daeMix, [mixTop, mixBottom]).ok, true);
eq('manual full', hrule.manualRuleCondition('domain_full', ' Example.COM '), 'domain(full: example.com)');
eq('manual suffix strips scheme/path/star', hrule.manualRuleCondition('domain_suffix', 'https://*.example.com/x'), 'domain(suffix: example.com)');
eq('manual keyword', hrule.manualRuleCondition('domain_keyword', 'example'), 'domain(keyword: example)');
eq('manual dip bare', hrule.manualRuleCondition('dip', '1.2.3.4'), 'dip(1.2.3.4/32)');
eq('manual dip cidr', hrule.manualRuleCondition('dip', '1.2.3.0/24'), 'dip(1.2.3.0/24)');
eq('manual sip v6', hrule.manualRuleCondition('sip', 'fd00::1'), 'sip(fd00::1/128)');
eq('manual empty', hrule.manualRuleCondition('domain_full', '  '), '');
eq('manual ip as domain rejected', hrule.manualRuleCondition('domain_full', '1.2.3.4'), '');
eq('manual domain as ip rejected', hrule.manualRuleCondition('dip', 'example.com'), '');
eq('manual bad octet rejected', hrule.manualRuleCondition('dip', '1.2.3.999'), '');
eq('manual bad prefix rejected', hrule.manualRuleCondition('dip', '1.2.3.4/33'), '');
eq('manual syntax chars rejected', hrule.manualRuleCondition('domain_keyword', 'a(b)'), '');
eq('dae no routing refused', dae.writeModeTarget('global {\n}\n', 'proxy').ok, false);

// ---- wide layout + shortcuts (1.5.11)
eq('wide phone narrow', wide.isWide(412), false);
eq('wide just below breakpoint', wide.isWide(839), false);
eq('wide at breakpoint', wide.isWide(840), true);
eq('wide tablet', wide.isWide(1280), true);
eq('content narrow full', wide.contentWidth(412), 412);
eq('content at breakpoint', wide.contentWidth(840), 744);
eq('content capped', wide.contentWidth(1920), 1024);
eq('content uncapped wide', wide.contentWidth(1000), 904);
eq('shortcut ctrl+1', wide.shortcutAction(2001, true, false), 'tab0');
eq('shortcut ctrl+6', wide.shortcutAction(2006, true, false), 'tab5');
eq('shortcut ctrl+7 none', wide.shortcutAction(2007, true, false), '');
eq('shortcut digit no ctrl', wide.shortcutAction(2001, false, false), '');
eq('shortcut ctrl+tab', wide.shortcutAction(2049, true, false), 'next');
eq('shortcut ctrl+shift+tab', wide.shortcutAction(2049, true, true), 'prev');
eq('shortcut ctrl+f', wide.shortcutAction(2022, true, false), 'search');
eq('shortcut esc', wide.shortcutAction(2070, false, false), 'esc');
eq('shortcut plain f none', wide.shortcutAction(2022, false, false), '');

// ---- connection start parsing + age (1.5.12: honk may omit started_at)
const TSTART = Date.UTC(2026, 11, 23, 5, 4, 5, 123);
eq('iso Z millis', mod.parseIsoMillis('2026-12-23T05:04:05.123Z'), TSTART);
eq('iso +08:00', mod.parseIsoMillis('2026-12-23T13:04:05.123+08:00'), TSTART);
eq('iso +0800', mod.parseIsoMillis('2026-12-23T13:04:05.123+0800'), TSTART);
eq('iso nanos truncated', mod.parseIsoMillis('2026-12-23T05:04:05.123456789Z'), TSTART);
eq('iso space separator', mod.parseIsoMillis('2026-12-23 05:04:05.123Z'), TSTART);
eq('epoch seconds', mod.parseIsoMillis(String(TSTART / 1000)), TSTART);
eq('epoch millis', mod.parseIsoMillis(String(TSTART)), TSTART);
eq('epoch micros', mod.parseIsoMillis(String(TSTART * 1000)), TSTART);
eq('epoch nanos', mod.parseIsoMillis(String(TSTART * 1000000)), TSTART);
eq('start missing empty', mod.parseIsoMillis(''), 0);
eq('start null-ish', mod.parseIsoMillis('null'), 0);
eq('start junk', mod.parseIsoMillis('not-a-time'), 0);
eq('start invalid month', mod.parseIsoMillis('2026-13-23T05:04:05Z'), 0);
eq('age unknown start', mod.connAgeMillis(0, 0, TSTART + 60000), -1);
eq('age normal', mod.connAgeMillis(TSTART, 0, TSTART + 60000), 60000);
eq('age closed', mod.connAgeMillis(TSTART, TSTART + 30000, TSTART + 60000), 30000);
eq('age future clamps 0', mod.connAgeMillis(TSTART + 60000, 0, TSTART), 0);

// ---- connection error classification (1.5.13: plain-language failure card)
eq('cerr connect code', cerr.classifyConnError(2300007, 0, ''), 'unreachable');
eq('cerr connect rcp code', cerr.classifyConnError(1007900007, 0, ''), 'unreachable');
eq('cerr timeout code', cerr.classifyConnError(2300028, 0, ''), 'timeout');
eq('cerr dns code', cerr.classifyConnError(2300006, 0, ''), 'dns');
eq('cerr cleartext code', cerr.classifyConnError(2300997, 0, ''), 'cleartext');
eq('cerr raw english connect', cerr.classifyConnError(-1, 0, 'Failed to connect to the server'), 'unreachable');
eq('cerr refused', cerr.classifyConnError(0, 0, 'Connection refused'), 'unreachable');
eq('cerr timeout msg', cerr.classifyConnError(0, 0, 'Connection timed out'), 'timeout');
eq('cerr dns msg', cerr.classifyConnError(0, 0, 'Unable to resolve host'), 'dns');
eq('cerr cleartext msg', cerr.classifyConnError(0, 0, 'Cleartext HTTP traffic not permitted'), 'cleartext');
eq('cerr 401', cerr.classifyConnError(0, 401, ''), 'auth');
eq('cerr 403', cerr.classifyConnError(0, 403, ''), 'auth');
eq('cerr http 500', cerr.classifyConnError(0, 500, 'boom'), 'http');
eq('cerr unknown', cerr.classifyConnError(0, 0, 'something odd'), 'unknown');
eq('cerr reason key', cerr.connReasonKey('unreachable'), 'conn_reason_unreachable');
eq('cerr reason key fallback', cerr.connReasonKey(''), 'conn_reason_unknown');

// ---- promo (1.5.16 one-time delayed recommendation popup)
eq('promo first launch never', promo.promoDue(T0, 1, false, T0), false);
eq('promo not yet 3 days', promo.promoDue(T0, 5, false, T0 + 2 * DAY), false);
eq('promo not yet 3 launches', promo.promoDue(T0, 2, false, T0 + 5 * DAY), false);
eq('promo due at 3 days + 3 launches', promo.promoDue(T0, 3, false, T0 + 3 * DAY), true);
eq('promo done never again', promo.promoDue(T0, 9, true, T0 + 30 * DAY), false);
eq('promo unrecorded never', promo.promoDue(0, 9, false, T0 + 30 * DAY), false);

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed === 0 ? 0 : 1);
