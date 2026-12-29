// Headline, actions, four example screens, installation and privacy.
const copy = {
  tr: [
    'Ücretsiz ve açık kaynaklı', 'MacBook’un ne durumda?',
    'Pil sağlığını, çipi, belleği ve disk kapasitesini tek bakışta gör. İkinci el bir MacBook alırken kilit ve yönetim uyarılarını kontrol et.',
    'Mac için indir', 'Tanıtımı izle', 'Kendi Mac’im', 'Satın alma', 'Fiziksel testler',
    'Örnek taramada %93 pil kapasitesi 5 puan düşürdü. Hızlı tarama yük altında performansı ölçmez.',
    'Bu örnekte ön puan 95 ama Etkinleştirme Kilidi açık. Satıcı kilidi kaldırmadan ödeme yapma.',
    'Ekranı, klavyeyi, bağlantıları ve sesi 13 adımda dene. Kontrolleri sen başlatırsın.',
    'Kurulum', 'Apple’ın noter denetiminden geçti. DMG’yi açıp MacScore Neo’yu sağdaki Uygulamalar klasörüne sürükle.',
    'Gizlilik', 'Tarama bu Mac’te çalışır. Raporu yalnızca sen kaydeder veya paylaşırsın.', 'Dil', 'Kapat',
    'Klasik', 'Sağ üstteki palet menüsünden Neo veya Klasik’i seç. Tema değiştirirken tarama sonuçların korunur.'
  ],
  en: [
    'Free and open source', 'How’s your MacBook doing?',
    'See battery health, chip, memory and storage at a glance. Buying used? Check for Activation Lock and device management before you pay.',
    'Download for Mac', 'Watch the video', 'My Mac', 'Buying a Mac', 'Physical tests',
    'In this example, 93% battery capacity costs 5 points. A quick scan does not measure performance under load.',
    'This example scores 95, but Activation Lock is on. Wait for the seller to remove the lock before paying.',
    'Try the screen, keyboard, ports and audio in 13 steps. You choose when to start.',
    'Installation', 'Notarized by Apple. Open the DMG and drag MacScore Neo to the Applications folder on the right.',
    'Privacy', 'The scan runs locally. You decide whether to save or share a report.', 'Language', 'Close',
    'Classic', 'Choose Neo or Classic from the palette menu at the top right. Switching themes keeps your scan results.'
  ],
  de: [
    'Kostenlos und quelloffen', 'Wie fit ist dein MacBook?',
    'Akkuzustand, Chip, Arbeitsspeicher und Laufwerk auf einen Blick. Prüfe beim Gebrauchtkauf die Aktivierungssperre und die Geräteverwaltung.',
    'Für Mac laden', 'Video ansehen', 'Mein Mac', 'Mac kaufen', 'Gerätetests',
    'Im Beispiel kosten 93 % Akkukapazität 5 Punkte. Der Schnellscan misst keine Leistung unter Last.',
    '95 Punkte, aber die Aktivierungssperre ist aktiv. Zahle erst, wenn der Verkäufer sie entfernt hat.',
    'Teste Display, Tastatur, Anschlüsse und Ton in 13 Schritten. Du startest die Tests selbst.',
    'Installation', 'Von Apple notarisiert. Öffne die DMG-Datei und ziehe MacScore Neo nach rechts in den Ordner „Programme“.',
    'Datenschutz', 'Der Scan läuft lokal. Du entscheidest, ob du einen Bericht speicherst oder teilst.', 'Sprache', 'Schließen',
    'Klassisch', 'Wähle oben rechts im Palettenmenü „Neo“ oder „Klassisch“. Deine Scanergebnisse bleiben erhalten.'
  ],
  fr: [
    'Gratuit et open source', 'Comment va votre MacBook ?',
    'Vérifiez la batterie, la puce, la mémoire et le stockage. Pour un achat d’occasion, contrôlez aussi le verrouillage d’activation et la gestion à distance.',
    'Télécharger pour Mac', 'Voir la vidéo', 'Mon Mac', 'Achat', 'Tests physiques',
    'Dans cet exemple, une batterie à 93 % coûte 5 points. L’analyse rapide ne mesure pas les performances en charge.',
    'Malgré 95 points, le verrouillage d’activation est actif. Attendez que le vendeur le retire avant de payer.',
    'Vérifiez écran, clavier, ports et son en 13 étapes. Vous choisissez quand commencer.',
    'Installation', 'MacScore Neo a été notarié par Apple. Ouvrez le DMG et faites glisser l’app vers le dossier Applications à droite.',
    'Confidentialité', 'L’analyse est locale. Vous décidez si vous enregistrez ou partagez le rapport.', 'Langue', 'Fermer',
    'Classique', 'Choisissez Neo ou Classique dans le menu de la palette en haut à droite. Vos résultats sont conservés.'
  ],
  es: [
    'Gratis y de código abierto', '¿Cómo está tu MacBook?',
    'Consulta el estado de la batería, el chip, la memoria y el almacenamiento. Antes de comprar, revisa el bloqueo de activación y la gestión del dispositivo.',
    'Descargar para Mac', 'Ver vídeo', 'Mi Mac', 'Compra', 'Pruebas físicas',
    'En este ejemplo, una capacidad del 93 % resta 5 puntos. El análisis rápido no mide el rendimiento bajo carga.',
    'La puntuación es de 95, pero el bloqueo de activación sigue activo. No pagues hasta que el vendedor lo quite.',
    'Comprueba la pantalla, el teclado, los puertos y el sonido en 13 pasos. Tú decides cuándo empezar.',
    'Instalación', 'Apple ha notarizado MacScore Neo. Abre el DMG y arrastra la app a la carpeta Aplicaciones de la derecha.',
    'Privacidad', 'El análisis se ejecuta en tu Mac. Tú decides si guardas o compartes el informe.', 'Idioma', 'Cerrar',
    'Clásico', 'Elige Neo o Clásico en el menú de la paleta de arriba a la derecha. Tus resultados se conservan al cambiar de tema.'
  ],
  it: [
    'Gratis e open source', 'Come sta il tuo MacBook?',
    'Controlla batteria, chip, memoria e spazio di archiviazione. Prima di acquistare un Mac usato, verifica il blocco di attivazione e la gestione remota.',
    'Scarica per Mac', 'Guarda il video', 'Il mio Mac', 'Acquisto', 'Test fisici',
    'In questo esempio la batteria al 93% costa 5 punti. La scansione rapida non misura le prestazioni sotto carico.',
    '95 punti, ma il blocco di attivazione è attivo. Attendi che il venditore lo rimuova prima di pagare.',
    'Prova schermo, tastiera, porte e audio in 13 passaggi. Decidi tu quando iniziare.',
    'Installazione', 'MacScore Neo è stato autenticato da Apple. Apri il DMG e trascina l’app nella cartella Applicazioni a destra.',
    'Privacy', 'La scansione avviene sul Mac. Scegli tu se salvare o condividere il rapporto.', 'Lingua', 'Chiudi',
    'Classico', 'Scegli Neo o Classico dal menu della tavolozza in alto a destra. I risultati restano disponibili anche se cambi tema.'
  ],
  'pt-BR': [
    'Grátis e de código aberto', 'Como está seu MacBook?',
    'Confira a saúde da bateria, o chip, a memória e o armazenamento. Ao comprar um Mac usado, verifique o Bloqueio de Ativação e o gerenciamento do dispositivo.',
    'Baixar para Mac', 'Ver vídeo', 'Meu Mac', 'Compra', 'Testes físicos',
    'Neste exemplo, a capacidade de 93% da bateria reduz a nota em 5 pontos. A análise rápida não mede o desempenho sob carga.',
    'Mesmo com 95 pontos, o Bloqueio de Ativação está ativo. Espere o vendedor removê-lo antes de pagar.',
    'Teste tela, teclado, portas e áudio em 13 etapas. Você escolhe quando começar.',
    'Instalação', 'O MacScore Neo foi autenticado pela Apple. Abra o DMG e arraste o app para a pasta Aplicativos à direita.',
    'Privacidade', 'A análise é local. Você decide se quer salvar ou compartilhar o relatório.', 'Idioma', 'Fechar',
    'Clássico', 'Escolha Neo ou Clássico no menu da paleta no canto superior direito. Seus resultados são mantidos ao trocar de tema.'
  ],
  ja: [
    '無料・オープンソース', 'MacBookの調子は？',
    'バッテリーの状態、チップ、メモリ、ストレージ容量を一覧で確認。中古購入の際は、アクティベーションロックやデバイス管理の有無も確認できます。',
    'Mac版をダウンロード', '動画を見る', '自分のMac', '購入前', '動作テスト',
    'この例ではバッテリー容量が93%のため5点減点。クイックスキャンでは負荷時の性能を測定しません。',
    'この例は95点でもアクティベーションロックが有効です。販売者が解除するまで支払いを控えてください。',
    '画面、キーボード、端子、音声などを13ステップで確認。テストは任意のタイミングで開始できます。',
    'インストール', 'Apple の公証を受けています。DMG を開き、MacScore Neo を右側の「アプリケーション」フォルダにドラッグしてください。',
    'プライバシー', 'スキャンはMac上で実行します。レポートの保存や共有は任意です。', '言語', '閉じる',
    'クラシック', '右上のパレットメニューで「Neo」または「クラシック」を選べます。テーマを切り替えてもスキャン結果は保持されます。'
  ],
  ko: [
    '무료 오픈 소스', '내 MacBook의 상태는?',
    '배터리 성능 상태, 칩, 메모리, 저장 용량을 한눈에 확인하세요. 중고로 구매할 때는 활성화 잠금과 기기 관리 상태도 확인하세요.',
    'Mac용 다운로드', '영상 보기', '내 Mac', '구매 전', '기능 테스트',
    '이 예시에서는 배터리 용량이 93%여서 5점이 차감됩니다. 빠른 검사는 부하 상태의 성능을 측정하지 않습니다.',
    '95점이어도 활성화 잠금이 켜져 있습니다. 판매자가 잠금을 해제한 후 결제하세요.',
    '화면, 키보드, 포트와 소리를 13단계로 확인하세요. 원할 때 테스트를 시작합니다.',
    '설치', 'Apple 공증을 받았습니다. DMG를 열고 MacScore Neo를 오른쪽 응용 프로그램 폴더로 드래그하세요.',
    '개인정보 보호', '검사는 Mac에서 실행됩니다. 보고서 저장과 공유는 사용자가 선택합니다.', '언어', '닫기',
    '클래식', '오른쪽 위 팔레트 메뉴에서 Neo 또는 클래식을 선택하세요. 테마를 바꿔도 검사 결과는 유지됩니다.'
  ],
  'zh-Hans': [
    '免费开源', '你的 MacBook 状态如何？',
    '一览电池健康、芯片、内存和存储容量。购买二手 MacBook 时，还能检查激活锁和设备管理状态。',
    '下载 Mac 版', '观看视频', '我的 Mac', '购买前检查', '硬件测试',
    '此示例中，电池容量为 93%，扣除 5 分。快速扫描不测量负载下的性能。',
    '此设备虽有 95 分，但激活锁仍处于开启状态。请等卖家解除后再付款。',
    '通过 13 个步骤测试屏幕、键盘、接口和声音。由你决定何时开始。',
    '安装', 'MacScore Neo 已通过 Apple 公证。打开 DMG，将 MacScore Neo 拖到右侧的“应用程序”文件夹。',
    '隐私', '扫描在本机运行。是否保存或分享报告由你决定。', '语言', '关闭',
    '经典', '在右上角的调色板菜单中选择 Neo 或经典主题。切换主题时会保留扫描结果。'
  ],
  ru: [
    'Бесплатно и с открытым кодом', 'Как ваш MacBook?',
    'Проверьте аккумулятор, процессор, память и накопитель. Перед покупкой проверьте блокировку активации и управление устройством.',
    'Скачать для Mac', 'Смотреть видео', 'Мой Mac', 'Покупка', 'Проверки',
    'В этом примере ёмкость аккумулятора 93 % снижает оценку на 5 баллов. Быстрая проверка не измеряет производительность под нагрузкой.',
    'Несмотря на 95 баллов, блокировка активации включена. Не платите, пока продавец её не снимет.',
    'Проверьте экран, клавиатуру, порты и звук за 13 шагов. Вы сами запускаете тесты.',
    'Установка', 'MacScore Neo прошёл нотариальную проверку Apple. Откройте DMG и перетащите приложение в папку «Программы» справа.',
    'Конфиденциальность', 'Проверка выполняется на Mac. Вы сами решаете, сохранять ли отчёт и делиться ли им.', 'Язык', 'Закрыть',
    'Классическая', 'В меню с палитрой справа вверху выберите тему Neo или «Классическая». При смене темы результаты сохраняются.'
  ]
};

const language = document.querySelector('#language');
const screens = [...document.querySelectorAll('[data-view]')];
const preview = document.querySelector('#preview');
const film = document.querySelector('#film');
const video = film.querySelector('video');
let current = 0;
let captionLanguage;

function render() {
  const locale = language.value;
  const strings = copy[locale];
  document.documentElement.lang = locale;
  document.title = 'MacScore Neo · ' + strings[1];
  document.querySelector('meta[name="description"]').content = strings[2];
  document.querySelectorAll('[data-copy]').forEach(item => {
    item.textContent = strings[item.dataset.copy];
  });
  language.setAttribute('aria-label', strings[15]);
  document.querySelector('#close').setAttribute('aria-label', strings[16]);
  screens.forEach((item, i) => item.setAttribute('aria-pressed', String(i === current)));

  preview.src = locale + '-' + screens[current].dataset.view + '.jpg';
  const detail = strings[screens[current].dataset.detail];
  preview.alt = screens[current].textContent + ' · ' + detail;
  document.querySelector('#detail').textContent = detail;
}

const preferred = navigator.languages.map(l => Object.keys(copy).find(k => k.slice(0, 2) === l.slice(0, 2))).find(Boolean);
const requested = new URLSearchParams(location.search).get('lang');
language.value = Object.hasOwn(copy, requested) ? requested : preferred || 'en';
language.onchange = () => {
  const url = new URL(location.href);
  url.searchParams.set('lang', language.value);
  history.replaceState(null, '', url);
  render();
};
screens.forEach((item, i) => item.onclick = () => { current = i; render(); });
document.querySelector('#watch').onclick = () => {
  const locale = language.value;
  const mobile = window.matchMedia('(max-width: 760px)').matches;
  const turkish = locale === 'tr';
  const source = turkish
    ? (mobile ? 'launch-mobile.mp4?v=6' : 'launch.mp4?v=6')
    : (mobile ? 'launch-en-mobile.mp4?v=6' : 'launch-en.mp4?v=6');
  const changed = video.getAttribute('src') !== source;
  // Switch tracks before loading the film so the previous opening cue disappears.
  if (changed || captionLanguage !== locale) {
    captionLanguage = locale;
    for (const track of video.textTracks) {
      track.mode = track.language === locale ? 'showing' : 'disabled';
    }
  }
  if (changed) {
    video.lang = turkish ? 'tr' : 'en';
    video.poster = turkish ? 'poster.jpg?v=6' : 'poster-en.jpg?v=6';
    video.src = source;
  }
  film.showModal();
  video.play().catch(() => {}); // Native controls remain available if autoplay is restricted.
};
document.querySelector('#close').onclick = () => film.close();
film.onclose = () => { video.pause(); video.currentTime = 0; };
render();
