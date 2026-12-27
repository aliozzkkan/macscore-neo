// MacScore-Sale-1: P-256 ECDSA, IEEE P1363 signatures and uncompressed public keys.
// A key is scoped to one snapshot. Only an independently saved code pins that snapshot.
const utf8 = new TextEncoder();
const decodeText = bytes => new TextDecoder('utf-8', {fatal:true,ignoreBOM:true}).decode(bytes);
const b64 = bytes => btoa(String.fromCharCode(...new Uint8Array(bytes)));
const from64 = s => Uint8Array.from(atob(s), c=>c.charCodeAt(0));
const algorithm = {name:'ECDSA', namedCurve:'P-256'};
const signing = {name:'ECDSA', hash:'SHA-256'};
const message = payload => utf8.encode('MacScore.sale.v1\n'+payload);
const format = 'MacScore-Sale-1';
async function hash(bytes) {
  const digest = new Uint8Array(await crypto.subtle.digest('SHA-256',bytes));
  return Array.from(digest,x=>x.toString(16).padStart(2,'0')).join('');
}
async function saleCode(bytes) {
  const hex = (await hash(bytes)).slice(0,32).toUpperCase();
  return 'MS-'+hex.match(/.{8}/g).join('-');
}
function checkedSnapshot(s) {
  const f=s.facts;
  const bad = () => {throw Error('invalid');};
  if (!rules.supported.includes(s.version) || typeof s.demo!=='boolean' || !/^[a-f0-9]{32}$/.test(s.salt) ||
      !/^[a-f0-9]{64}$/.test(s.device) || typeof s.createdAt!=='string' ||
      new Date(s.createdAt).toISOString().replace('.000Z','Z')!==s.createdAt ||
      !(Date.parse(s.createdAt)>=0)) bad();
  if (!f.modelID || !['macOS','estimated','unknown'].includes(f.capacitySource)) bad();
  for (const id of ['modelID','model','chip','os','memory']) {
    if (f[id]!=null && (typeof f[id]!=='string' || f[id].length>96 || /[\p{Cc}\p{Cf}]/u.test(f[id]))) bad();
  }
  for (const [id,min,max] of [['capacity',1,100],['cycles',0,100000],['diskBytes',1,Number.MAX_SAFE_INTEGER],
                               ['recentPanics',0,Number.MAX_SAFE_INTEGER]]) {
    if (f[id]!=null && (!Number.isSafeInteger(f[id]) || f[id]<min || f[id]>max)) bad();
  }
  if (f.load!=null) validateLoad(f.load,bad);
  if (f.diagnostics!=null) validateDiagnostics(f.diagnostics,bad);
  if (f.solidState!=null && typeof f.solidState!=='boolean') bad();
  for (const field of ['condition','smart','sip','lock','mdm','ade']) {
    if (typeof f[field]!=='string'||!Object.hasOwn(rules[field],f[field])) bad();
  }
  if (Array.isArray(s.answers) || typeof s.answers!=='object') bad();
  for (const [id,value] of Object.entries(s.answers)) {
    if (!rules.skipped.some(x=>x.id===id) || typeof value!=='boolean') bad();
  }
  if (f.physical!=null) {
    if(typeof f.physical!=='object'||Array.isArray(f.physical)) bad();
    for(const [key,value] of Object.entries(f.physical))
      if(!rules.steps.some(x=>x.id===key)||typeof value!=='boolean') bad();
    for(const {id} of rules.skipped) {
      const steps=rules.steps.filter(x=>x.group===id);
      const result=steps.some(x=>f.physical[x.id]===false)?false:
        steps.every(x=>x.id==='touch'||f.physical[x.id]===true)?true:undefined;
      if(s.answers[id]!==result) bad();
    }
  }
  const computed = assess(f,s.answers,s.createdAt,true,s.version);
  if (computed.score==null || computed.score!==s.score || computed.coverage!==s.coverage ||
      computed.decision!==s.decision) bad();
  return computed;
}
