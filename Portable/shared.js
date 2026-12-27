const $ = id => document.getElementById(id);
const labels = {pass:'Uygun', critical:'Kritik', warning:'Dikkat', unknown:'Belirsiz', info:'Bilgi', skipped:'Atlandı'};
// Weights and loss curves come from the same Swift code as the two desktop apps.
function assessV2(f,createdAt,auto,security,health,manual,known) {
  const nvme=f.diagnostics?.nvme;
  const failed=health.some(x=>x.id==='nvme' && x.state==='critical');
  const wear=rules.wearLoss[f.capacity??100];
  const cycle=known?rules.cycleLoss[Math.min(f.cycles??0,rules.cycleLoss.length-1)]:0;
  const service=f.condition==='service'?rules.serviceLoss:0;
  for (const rows of [health,manual]) rows.forEach((row,i)=>{
    const weight=rules.weights[row.id];
    if(weight==null) return;
    let loss=row.points==null?null:row.points===row.weight?0:weight;
    let detail=row.detail;
    switch(row.id) {
      case 'capacity':
        loss=f.capacity==null || f.condition==='unknown'?null:Math.max(wear,cycle,service);
        if(loss>0) detail+=' '+(service===loss?'Servis uyarısı':cycle>wear?'Döngü sayısı':'Kapasite')+' esas alındı.';
        break;
      case 'condition': loss=null; break;
      case 'panics':
        if(f.recentPanics==null) return;
        loss=Math.min(2,f.recentPanics); break;
      case 'nvme':
        if(!failed && nvme.used==null) return;
        loss=failed?weight:rules.diskLoss[nvme.used]; break;
      case 'stability':
        if(!f.load.fault && f.load.drop!=null) {
          loss=rules.dropLoss[f.load.drop];
          detail+=' İşlemci hız kaybı %'+f.load.drop+'.';
        }
        break;
    }
    rows[i]={...row,weight,detail,points:loss==null?undefined:weight-loss};
  });
  const measured=health.concat(manual).filter(x=>x.points!=null);
  const coverage=measured.reduce((sum,x)=>sum+x.weight,0);
  const earned=measured.reduce((sum,x)=>sum+x.points,0);
  const missing=health.filter(x=>(x.weight||x.id==='condition') && x.state==='unknown');
  const limits=rules.limits;
  const limit=Math.min(
    f.smart==='failing' || failed?limits.smart:100,
    f.condition==='service'||f.capacity<rules.threshold?limits.capacity:100,
    ...manual.filter(x=>x.state==='warning').map(x=>limits[x.id]??100));
  const raw=100-coverage+earned;
  const interrupted=f.load?.fault || f.load?.thermal>=2;
  const score=interrupted || missing.length ? undefined : Math.min(raw,limit);
  const all=security.concat(health,manual);
  const decision=all.some(x=>x.state==='critical')?'stop':all.some(x=>x.state==='warning')?'review':
    missing.length || security.some(x=>x.state==='unknown')?'verify':'handover';
  const losses=measured.filter(x=>x.points<x.weight).map(x=>x.name+' −'+(x.weight-x.points));
  if(raw>limit) losses.push('Puan sınırı −'+(raw-limit));
  const explanation=interrupted?'Yük testi tamamlanmadı. Uyarıları inceleyin.':
    missing.length?'Puan için eksik ölçümler: '+missing.map(x=>x.name).join(', ')+'.':
    'V2 · '+earned+'/'+coverage+' puan doğrulandı. '+
    (coverage<100?'Ön puan üst sınırdır. '+(100-coverage)+' puanlık kontrol bekliyor. ':'')+losses.join(' · ');
  return {schemaVersion:1,version:rules.version,createdAt,demo:false,origin:auto?'portable':'manual',
    facts:f,health,security,manual,coverage,earned,score,decision,explanation,handover:rules.handover};
}

function assess(f, answers, started, auto, version=rules.version) {
  const v2=version===rules.version, legacy=!v2 && version!==rules.previous;
  const security = ['lock','mdm','ade','sip'].map(id => rules[id][f[id]]);
  const manual = rules.skipped.map((row,i) => {
    if (answers[row.id] === undefined) return row;
    return (answers[row.id] ? rules.passed : rules.failed)[i];
  });
  if (f.physical) manual.forEach((item,i)=>{
    const detail=rules.steps.filter(x=>x.group===item.id).map(({id,name})=>
      name+' · '+(f.physical[id]===true?'sorunsuz':f.physical[id]===false?'sorun var':'denenmedi')).join(' / ');
    manual[i]={...item,detail};
  });
  const capacity = {...rules.capacity[f.capacity || 0]};
  if (f.capacitySource !== 'macOS') {
    capacity.detail = capacity.detail.replace('macOS',f.capacitySource === 'estimated' ? 'tahmini' : 'elle girildi');
  }
  const known = Object.hasOwn(rules.models,f.modelID);
  const cycles = {id:'cycles', name:'Pil döngüsü', weight:0,
    state:f.cycles == null ? 'unknown' : known && f.cycles >= 1000 ? 'warning' : 'info',
    detail:f.cycles == null ? 'Döngü sayısı bilinmiyor.' : f.cycles + (known ? ' / 1000 döngü' : ' döngü. Model sınırı doğrulanamadı.')};
  const panics = {id:'panics', name:'Panik kayıtları', weight:0,
    state:f.recentPanics == null ? 'unknown' : f.recentPanics ? 'warning' : 'info',
    detail:f.recentPanics == null ? 'Tanı geçmişi doğrulanmadı.' : 'Son 30 günde ' + f.recentPanics + ' görünür kayıt. Geçmiş silinmiş olabilir.'};
  const health = [capacity,rules.condition[f.condition],cycles,rules.smart[f.smart],panics];
  if (rules.butterfly.includes(f.modelID)) health.push({id:'keyboardModel',name:'Klavye kontrolü',weight:0,state:'info',detail:'Kelebek klavyede her tuşu tekrarlı basış ve çift yazma için deneyin.'});
  if (f.diagnostics) health.push(...diagnosticRows(f));
  if(f.load) includeLoad(f.load,health,manual,legacy);
  if(v2) return assessV2(f,started,auto,security,health,manual,known);
  const measured = [...health,...manual].filter(x => x.points != null);
  const earned = measured.reduce((a,x) => a + x.points,0);
  const coverage = measured.reduce((a,x) => a + x.weight,0);
  const missing = health.filter(x=>x.weight && x.state==='unknown').map(x=>x.name);
  const incomplete=!legacy && (missing.length || f.load?.fault);
  const score = incomplete || coverage < rules.minimum ? undefined : Math.min(Math.round(100*earned/coverage),
    f.smart === "failing" || f.load?.fault === "disk" || health.some(x=>x.id==='nvme' && x.state==='critical') ? rules.storageCap : 100,
    f.condition === 'service' || (f.capacity??100) < rules.threshold ? rules.batteryCap : 100);
  const all = security.concat(health,manual);
  const decision = all.some(x => x.state === 'critical') ? 'stop' :
    all.some(x => x.state === 'warning') ? 'review' :
    security.concat(health.filter(x => x.weight)).some(x => x.state === 'unknown') ? 'verify' : 'handover';
  const explanation = incomplete ? (f.load?.fault ? 'Yük testi tamamlanmadı. Uyarıları inceleyin.' : 'Puan için eksik ölçümler: '+missing.join(', ')+'.') : score == null ? 'Puan için en az %' + rules.minimum + ' ağırlıklı kapsam gerekiyor.' :
    earned + '/' + coverage + ' ağırlıklı puan. ' + (score < Math.round(100*earned/coverage) ? 'Pil veya disk uyarısı puanı sınırladı.' : coverage < 100 ? 'Eksikler puanlamaya dahil edilmedi.' : 'Tüm puanlı alanlar tamamlandı.');
  return {schemaVersion:1, version, createdAt:started, demo:false,
    origin:auto ? 'portable' : 'manual', facts:f, health, security, manual, coverage, earned, score, decision, explanation, handover:rules.handover};
}

function element(tag,text,cls) {
  const el=document.createElement(tag);
  if (text != null) el.textContent=text;
  if (cls) el.className=cls;
  return el;
}
function group(title,rows) {
  const card=element('article');
  card.append(element('h2',title));
  for (const x of rows) {
    const item=element('div',null,'item'), head=element('div',null,'row');
    head.append(element('span',x.name+(x.weight ? ' · '+(x.points ?? '–')+'/'+x.weight : '')),
      element('span',labels[x.state],'tag '+x.state));
    item.append(head,element('p',x.detail)); card.append(item);
  }
  return card;
}

function specs(values) {
  return [values.modelID,values.chip,values.memory && (values.memory+' RAM'),
    values.diskBytes && (Math.round(values.diskBytes/1e9)+' GB '+(values.solidState?'SSD':'disk')),
    values.os && ('macOS '+values.os)].filter(Boolean).join(' · ');
}

function validateDiagnostics(d,bad) {
  function validate(obj,limits,flags) {
    if (typeof obj!=='object'||Array.isArray(obj)) bad();
    for (const [key,max] of Object.entries(limits))
      if (obj[key]!=null && (!Number.isSafeInteger(obj[key]) || obj[key]<0 || obj[key]>max)) bad();
    for (const key of flags) if(obj[key]!=null && typeof obj[key]!=='boolean') bad();
  }
  validate(d,{designMAh:100000,fullMAh:100000,cycleDelta:100000,watts:100000,packYear:100000,rawPercent:100},['modelMismatch','memoryMismatch']);
  const max=Number.MAX_SAFE_INTEGER;
  if (d.nvme!=null) validate(d.nvme,{used:255,critical:255,spare:100,threshold:100,errors:max,hours:max,writtenGB:max,unsafeShutdowns:max},['failed']);
}

function diagnosticRows(f) {
  const d=f.diagnostics, rows=[];
  const add=(id,name,detail,state='info')=>rows.push({id,name,detail,state,weight:0});
  if (d.fullMAh!=null && d.designMAh!=null && d.rawPercent!=null) {
    const mismatch=f.capacitySource==='macOS' && Math.abs((f.capacity??d.rawPercent)-d.rawPercent)>=10;
    add('pack','Pil hücreleri',d.fullMAh+' / '+d.designMAh+' mAh · %'+d.rawPercent+
      (mismatch?' · macOS ile fark ≥10 puan. Servis kaydını inceleyin.':''),mismatch?'warning':'info');
  }
  if (d.packYear) add('packYear','Pil üretim yılı',d.packYear+' · Tek başına değişim kanıtı değildir.');
  if (d.watts) add('charger','Adaptör',d.watts+' W · Bildirilen güç.');
  if (d.cycleDelta>1) add('cycleMismatch','Pil döngüsü','İki kaynaktaki döngüler uyuşmuyor.','warning');
  if (d.modelMismatch || d.memoryMismatch) add('identity','Donanım tutarsızlığı','Model veya bellek farklı. İlanı doğrulayın.','warning');
  const n=d.nvme;
  if(n) {
    const alert=n.failed || n.errors>0 || n.critical>0 || (n.spare??101)<(n.threshold??0);
    const names={used:'Kullanılan dayanıklılık (%)',spare:'Yedek (%)',errors:'Medya hatası',hours:'Saat',
      writtenGB:'Yazım (GB)',unsafeShutdowns:'Olağandışı kapanma',critical:'Uyarı kodu'};
    const detail=Object.keys(names).filter(k=>n[k]!=null).map(k=>names[k]+' '+n[k]).join(' · ');
    add('nvme','NVMe sayaçları',detail||'Sayaçlar okunamadı.',alert?'critical':n.used>=90?'warning':detail?'info':'unknown');
  }
  return rows;
}

const loadStops = {
  monitor:'Pil veya ısı durumu okunamadı.',
  pressure:'macOS bellek sıkışıklığı bildirdi.',
  timeout:'Ölçüm zamanında yanıt vermedi.',
  busy:'Başka bir yük testi çalışıyor olabilir.'
};

function validateLoad(r,bad) {
  const duration={full:180,deep:900}[r.mode];
  const bounded=(v,m,min=0)=>Number.isSafeInteger(v)&&v>=min&&v<=m;
  if(!['full','deep'].includes(r.mode)||!bounded(r.seconds,86400)||!bounded(r.rounds,1e8) ||
     !bounded(r.thermal??0,3)||!bounded(r.drop??0,100)||!bounded(r.drain??0,100) ||
     (r.fault!=null && !['cpu','gpu','ram','disk','thermal','battery','cancelled',...Object.keys(loadStops)].includes(r.fault)) ||
     (!r.fault && (r.seconds<duration || !r.rounds || !r.cpuRate || !r.memoryMiB))) bad();
  if ((r.parallelRate==null)!==(r.workers==null) || !bounded(r.workers??1,8,1) ||
      (r.diskRequested!=null && typeof r.diskRequested!=='boolean')) bad();
  for(const k of ['parallelRate','cpuRate','gpuRate','memoryMiB','writeMBps','readMBps'])
    if(r[k]!=null && !bounded(r[k],1e9,1)) bad();
}

function includeLoad(r,health,manual,legacy) {
  const weights={capacity:15,condition:5,smart:15,display:legacy?10:8,input:5,chassis:legacy?0:4,ports:legacy?5:4,media:legacy?5:4};
  for(const rows of [health,manual]) rows.forEach((x,i)=>{
    if(!Object.hasOwn(weights,x.id)) return;
    const weight=weights[x.id];
    rows[i]={...x,weight,points:weight && x.points!=null ? Math.round(x.points*weight/x.weight):undefined};
  });
  const add=(id,name,weight,value,unit,warn=false)=>{
    const error=r.fault===id && ['cpu','gpu','ram','disk'].includes(id);
    const ok=value!=null && !r.fault;
    health.push({id,name,weight,points:error||warn?0:ok && weight?weight:undefined,
      state:error?'critical':warn?'warning':ok?'pass':'unknown',
      detail:error?'Veri doğrulaması başarısız.':(value!=null?value+' '+unit:'Ölçüm yok.')+(r.fault?' Test tamamlanmadı.':'')});
  };
  add('cpu','İşlemci',8,r.cpuRate,'milyon işlem/sn');
  if(r.workers && r.parallelRate && !r.fault)
    health.push({id:'parallel',name:'Çok çekirdekli işlem',state:'info',weight:0,detail:r.workers+' iş parçacığında '+r.parallelRate+' milyon işlem/sn.'});
  add('gpu','Metal GPU',7,r.gpuRate,'bin öğe/sn');
  add('ram','Bellek',10,r.memoryMiB,'MiB');
  add('thermal','Isıl durum',10,['Normal','Hafif yükselmiş','Ciddi','Kritik'][r.thermal],
    r.drop!=null?'· CPU hız kaybı %'+r.drop:'',r.thermal>=2||r.fault==='thermal');
  const slow=!legacy && !r.fault && r.drop>=rules.dropThreshold;
  add('stability','Kararlılık',5,r.seconds,'sn · '+r.rounds+' tur'+(slow?' · Hız düştü. Soğuyunca tekrarlayın.':''),slow || ['cpu','gpu','ram','disk','thermal'].includes(r.fault));
  if(Object.hasOwn(loadStops,r.fault)) health.push({id:'protection',name:'Yük testi durdu',state:'warning',weight:0,detail:loadStops[r.fault]});
  if (legacy||r.diskRequested||r.writeMBps||r.readMBps||r.fault==='disk') add('disk','Geçici dosya',0,r.writeMBps,'MB/sn yazma · '+(r.readMBps??'–')+' MB/sn okuma');
  if(r.fault==='battery') health.push({id:'low',name:'Pil',state:'warning',weight:0,detail:'Düşük şarj nedeniyle test durdu.'});
  if(r.drain!=null) health.push({id:'drain',name:'Yükte tüketim',state:'info',weight:0,detail:r.drain+' yüzde puan.'});
}
