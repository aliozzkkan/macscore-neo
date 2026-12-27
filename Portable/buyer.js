let loaded;
let generation = 0;
let matchAttempt = 0;
$('version').textContent='MacScore '+rules.version;

async function verify(bytes) {
  const original=decodeText(bytes);
  const {format:kind,key,payload,signature}=JSON.parse(original);
  if (kind!==format || ![key,payload,signature].every(s=>typeof s==='string' && b64(from64(s))===s) ||
      JSON.stringify({format,key,payload,signature})!==original) throw Error('format');
  const raw=from64(key), sig=from64(signature);
  if (raw.length!==65 || raw[0]!==4 || sig.length!==64) throw Error('format');
  const pub=await crypto.subtle.importKey('raw',raw,algorithm,false,['verify']);
  const json=decodeText(from64(payload));
  if (!await crypto.subtle.verify(signing,pub,sig,message(json))) throw Error('invalid');
  const snapshot=JSON.parse(json);
  if (!rules.supported.includes(snapshot.version)) throw Error('version');
  return {digest:await hash(bytes),snapshot,computed:checkedSnapshot(snapshot),code:await saleCode(bytes)};
}

function notice(id,tone,text) {
  const node=$(id);
  node.className='tag '+tone;
  node.textContent=text;
  const mismatch=$('pin-state').classList.contains('critical') || $('device-state').classList.contains('critical');
  $('verdict').textContent=mismatch ? 'Eşleşme hatası · Ödemeyi durdurun' : rules.decision[loaded.computed.decision];
  $('verdict').className=mismatch ? 'stop' : loaded.computed.decision;
}
function pinCheck() {
  if (!loaded) return;
  const pin=$('pin').value.toUpperCase().replace(/[-\s]/g,'');
  if (!pin) return notice('pin-state','warning','İlan kodu karşılaştırılmadı.');
  if (pin===loaded.code.replaceAll('-','')) notice('pin-state','pass','İlan kodu eşleşti.');
  else notice('pin-state','critical','Kod eşleşmiyor. İlandaki dosyayı isteyin.');
}
async function serialCheck() {
  if (!loaded) return;
  const token=++matchAttempt;
  const value=$('serial').value.trim().toUpperCase();
  if (!value) return notice('device-state','warning','Cihaz eşleşmesi kontrol edilmedi.');
  if (!/^[A-Z0-9]{8,16}$/.test(value)) return notice('device-state','warning','Seri numarasını kontrol edin.');
  const {salt,device}=loaded.snapshot;
  notice('device-state','info','Karşılaştırılıyor…');
  const digest=await hash(utf8.encode('MacScore.device.v1|'+salt+'|'+value));
  if (token!==matchAttempt) return;
  if (digest===device) notice('device-state','pass','Seri numarası raporla eşleşti.');
  else notice('device-state','critical','Seri numarası eşleşmiyor. Ödemeyi durdurun.');
}
function showResult() {
  const {snapshot:s,computed:r,code}=loaded;
  const f=s.facts;
  $('code').textContent=code;
  $('example').hidden=!s.demo;
  $('source').textContent=s.demo ? 'ÖRNEK · GERÇEK CİHAZ DEĞİL' : 'SATICI RAPORU';
  $('device').textContent=Object.hasOwn(rules.models,f.modelID) ? rules.models[f.modelID] : f.model || f.modelID;
  $('specs').textContent=specs(f);
  $('score').textContent=r.score;
  document.querySelector('.ring').style.setProperty('--fraction',r.score+'%');
  $('coverage').textContent='Kapsam %'+r.coverage;
  $('verdict').textContent=rules.decision[r.decision];
  $('verdict').className=r.decision;
  const date=new Date(s.createdAt), age=Date.now()-date.getTime();
  $('stamp').textContent='Tarama · '+date.toLocaleString('tr-TR')+' · Satıcının cihaz saatine göre';
  $('age').hidden=age>=-300000 && age<=7*86400000;
  $('age').textContent=age<0 ? 'Tarama zamanı gelecekte görünüyor. Saati kontrol edin.' : 'Tarama 7 günden eski. Yeni rapor isteyin.';
  $('hardware').replaceChildren(group('Devir ve güvenlik',r.security),group('Donanım',r.health));
  $('manual').replaceChildren(group('Fiziksel testler · Satıcı beyanı',r.manual));
  $('info').textContent=r.explanation+' Puan ve karar ölçümlerden yeniden hesaplandı.';
  $('tip').textContent=rules.handover;
  pinCheck();
  serialCheck();
  $('review').hidden=false;
}
$('pin').oninput=pinCheck;
$('serial').oninput=()=>{clearHistory();serialCheck();};
$('print').onclick=()=>window.print();
$('file').onchange=()=>loadSale($('file').files[0]);
$('demo').onclick=()=>{
  $('file').value='';
  $('pin').value='';
  loadSale(new Blob([from64('/*EXAMPLE*/')]));
};
async function loadSale(file) {
  const token=++generation;
  ++matchAttempt;
  loaded=null;
  clearHistory();
  ++receiptAttempt;
  $('registration').value='';
  $('public-key').value='';
  $('stamp-status').textContent='';
  $('review').hidden=true;
  $('error').hidden=true;
  $('serial').value='';

  if (!file) return;
  try {
    if (!crypto.subtle) throw Error('crypto');
    if (file.size>32768) throw Error('format');
    const result=await verify(await file.arrayBuffer());
    if (token!==generation) return;
    loaded=result;
    showResult();
  } catch (error) {
    if (token!==generation) return;
    loaded=null;
    $('error').hidden=false;
    $('error').textContent=error.message==='crypto' ? 'Bu ortam imzayı kontrol edemiyor. Güncel bir tarayıcı kullanın.' :
      error.message==='version' ? 'Bu sürüm desteklenmiyor. Raporla aynı MacScore sürümünü kullanın.' :
      'Dosya doğrulanamadı. İmza geçersiz, veri eksik veya dosya biçimi yanlış. Satıcıdan orijinal imzalı raporu isteyin.';
  }
};

let receiptAttempt=0;
$('public-key').onchange=$('registration').onchange=async()=>{
  const token=++receiptAttempt, state=$('stamp-status');
  state.className='';
  state.textContent='';
  const receipt=$('registration').files[0], key=$('public-key').files[0];
  if(!loaded || !receipt || !key) return;
  const {digest}=loaded;
  try {
    if(receipt.size>2048 || key.size>512) throw Error();
    const r=JSON.parse(await receipt.text());
    if(r.digest!==digest || Object.keys(r).length!==3 ||
       new Date(r.registeredAt).toISOString().replace('.000Z','Z')!==r.registeredAt) throw Error();
    const pub=await crypto.subtle.importKey('spki',await key.arrayBuffer(),algorithm,false,['verify']);
    const data=utf8.encode('MacScore.registration.v1\n'+digest+'\n'+r.registeredAt);
    if(!await crypto.subtle.verify(signing,pub,from64(r.signature),data)) throw Error();
    if(token!==receiptAttempt) return;
    state.textContent='Bu anahtara göre kayıt zamanı · '+r.registeredAt+' · Ölçümlerin doğruluğunu kanıtlamaz.';
    state.className='tag pass';
  } catch {
    if(token!==receiptAttempt) return;
    state.textContent='Kayıt zamanı doğrulanamadı. Dosyayı, belgeyi ve anahtarı kontrol edin.';
    state.className='tag critical';
  }
};

let historyAttempt=0;
function clearHistory(){
  ++historyAttempt;
  $('previous').value='';
  $('trend').replaceChildren();
}
$('previous').onchange=async()=>{
  const token=++historyAttempt, list=Array.from($('previous').files), trend=$('trend');
  const serial=$('serial').value.trim().toUpperCase();
  const primary=loaded;
  trend.replaceChildren();
  const matches=async s=>!s.demo && s.device===await hash(utf8.encode('MacScore.device.v1|'+s.salt+'|'+serial));
  if(!primary || list.length>50 || !/^[A-Z0-9]{8,16}$/.test(serial) || !(await matches(primary.snapshot))) {
    if(token===historyAttempt) trend.textContent='Önce mevcut raporla seri numarasını eşleştirin. En fazla 50 ek dosya seçin.';
    return;
  }
  const items=new Map([[primary.code,primary.snapshot]]);
  for(const file of list){
    if(token!==historyAttempt) return;
    if(file.size>32768) continue;
    try {
      const {code,snapshot}=await verify(await file.arrayBuffer());
      if(await matches(snapshot)) items.set(code,snapshot);
    } catch { /* Invalid or incompatible snapshots are counted as exclusions below. */ }
  }
  if(token!==historyAttempt) return;
  const history=Array.from(items.values()).sort((a,b)=>Date.parse(a.createdAt)-Date.parse(b.createdAt));
  trend.append(element('p',items.size+' eşleşen rapor · '+(list.length+1-items.size)+' dosya tekrar, geçersiz veya farklı cihaza ait.'));
  history.forEach((s,i)=>{
    const f=s.facts, prior=history[i-1]?.facts, card=element('article');
    card.append(element('b',new Date(s.createdAt).toLocaleString('tr-TR')+' · '+f.modelID),
      element('p','Pil %'+(f.capacity??'–')+' · '+(f.cycles??'–')+' döngü · SSD yazımı '+(f.diagnostics?.nvme?.writtenGB??'–')+' GB'));
    if(prior && (prior.cycles>f.cycles || f.capacity-prior.capacity>=10 ||
        prior.diagnostics?.nvme?.writtenGB>f.diagnostics?.nvme?.writtenGB ||
        prior.modelID!==f.modelID || (prior.diskBytes&&f.diskBytes&&prior.diskBytes!==f.diskBytes)))
      card.append(element('p','Değerlerde beklenmeyen değişim var. Servis kaydını ve ölçüm kaynaklarını karşılaştırın.','tag warning'));
    trend.append(card);
  });
};
