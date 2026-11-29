(function () {
  const params = new URLSearchParams(window.location.search);

  const state = {
    dir: params.get('dir') || 'a',
    screen: params.get('screen') || 'hero',
    lang: params.get('lang') || 'ar',
    vp: params.get('vp') || 'sm',
  };

  const SVG_ICONS = {
    home: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 10.5L12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"/></svg>',
    matches: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14.5 17.5L3 6V3h3l11.5 11.5M13 19l6-6m-3 3l4 4m-1-5l3-3"/><path d="M9.5 6.5L21 18v3h-3L6.5 9.5"/></svg>',
    champions: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M6 9H4a2 2 0 0 1-2-2V5h4m12 4h2a2 2 0 0 0 2-2V5h-4"/><path d="M6 3h12v7a6 6 0 0 1-12 0V3zm6 13v5m-4 0h8"/></svg>',
    bookings: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="4" width="18" height="17" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/></svg>',
    account: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="8" r="4"/><path d="M4 20a8 8 0 0 1 16 0"/></svg>',
  };

  const I18N = {
    ar: {
      studioTitle: 'استوديو التصميم البصري V3',
      studioSub: '3 اتجاهات بصرية متميزة • RTL عربي + EN LTR • أصول ثلاثية الأبعاد مخصصة بدون عملات افتراضية',
      compareBtn: 'مقارنة الـ3 + V2',
      modalClose: 'إغلاق المعاينة',
      nav: { home: 'الرئيسية', matches: 'المباريات', champions: 'الأبطال', bookings: 'حجوزاتي', account: 'حسابي' },
      screens: {
        hero: 'بطاقة الهيرو',
        my_team: 'فريقي (Immortal)',
        missions: 'المهام الشهرية',
        achievements: 'الأوسمة والجوائز',
        new_zero: 'فريق جديد (0 XP)',
        podium: 'منصة الأبطال والترتيب',
        championships: 'أقوى فريق والبطولات',
        public_profile: 'ملف فريق عام',
        vault: 'خزينة الأصول 3D',
      },
      dirMeta: {
        a: {
          title: 'الاتجاه A: Obsidian Arena Telemetry (مقصورة العمليات التنافسية)',
          sub: 'مستوحى من eFootball Matchday و EA Sports FC — زوايا مشطوفة هندسياً، خلفية نفق الملعب، شريط قياس دقيق وسلم الدروع.',
          chips: ['زاوية Chamfer 18px', 'خلفية نفق الملعب', 'شريط Telemetry بـ4 خلايا', 'أخضر CTA #9FDF02 فقط'],
        },
        b: {
          title: 'الاتجاه B: Heraldic Championship Glass (واجهة الكؤوس الملكية)',
          sub: 'مستوحى من League of Legends Regalia — شعار ثلاثي الأبعاد يطفو خارج الإطار، إضاءة حلقية مركّزة، ومنصات عرض زجاجية مهيبة.',
          chips: ['شعار طافٍ يكسر الإطار', 'إضاءة هالة مركزة', 'أعمدة منصة ثلاثية المستويات', 'واجهة احتفالية للأوسمة'],
        },
        c: {
          title: 'الاتجاه C: Kinetic Matchday Editorial (محور البطولات والبيانات)',
          sub: 'مستوحى من PlayStation Trophy Hub والبث الرياضي — خطوط ملعب قطرية 28°، منصة صدارة أفقية، وقوائم عالية الكثافة والوضوح.',
          chips: ['شبكة ملعب قطرية 28°', 'صدارة أفقية للمركز الأول', 'قوائم أوسمة صفّية', 'جداول مناطق المكافآت'],
        },
        compare: {
          title: 'المقارنة المباشرة: خط الأساس الحالي V2 مقابل الاتجاهات الثلاثة المقترحة V3',
          sub: 'أربعة أعمدة متجاورة توضّح الفارق المعماري البصري الكامل بين V2 السابق وكل اتجاه مقترح.',
          chips: ['V2 Baseline مسجل', 'Dir A • Arena', 'Dir B • Heraldic', 'Dir C • Editorial'],
        },
      },
      labels: {
        profile: 'الملف الشخصي',
        myTeam: 'فريقي',
        champions: 'الأبطال',
        teamProfile: 'ملف الفريق',
        playerName: 'كريم خالد',
        playerPos: 'المركز: CM',
        teamImmortal: 'أهلي أسوان الخالد QA',
        teamZero: 'فريق الصقر الصاعد QA',
        teamOther: 'نجوم النوبة',
        immortalAr: 'الخالد',
        legendaryAr: 'الأسطوري',
        noShieldAr: 'بدون درع',
        season1: 'الموسم الأول 2027 • ما قبل الإطلاق',
        seasonXp: 'خبرة الموسم',
        cumXp: 'التراكمية',
        championships: 'البطولات',
        wins: 'انتصارات',
        winPct: 'نسبة الفوز',
        streak: 'سلسلة',
        members: 'الأعضاء',
        rankPts: 'نقاط الترتيب',
        shareCard: 'مشاركة بطاقة الفريق',
        accountSection: 'الحساب السريع',
        editProfile: 'تعديل الملف الشخصي',
        editProfileSub: 'تحديث الاسم، رقم الهاتف، المركز وصورة اللاعب',
        openMyTeam: 'إدارة فريقي والمهام',
        openMyTeamSub: 'عرض الدرع، الأوسمة، والمهام الشهرية',
        maxRankReached: 'تم الوصول لأعلى رتبة في الموسم',
        weightedCond: 'شرط الخالد (موزونة)',
        totalChall: 'إجمالي التحديات: 70',
        monthlyStanding: 'الترتيب الشهري (11-2026)',
        recordText: '11 ف • 1 ت • 1 خ',
        vspSpecialGift: 'جائزة خاصة من VSP',
        giftStatus: 'قيد التجهيز',
        giftBody: 'تأهل فريقك في درع الخالدين للحصول على طقم رسمي خاص من VSP. حدد مقاسات اللاعبين.',
        playerSize: 'كريم خالد • المقاس L',
        freeHourTitle: 'جوائز بطل الشهر (ساعات مجانية)',
        freeHourMeta: 'متاحة للاستبدال على أي ملعب في أسوان بدون انتهاء',
        bookNow: 'احجز الآن',
        missionsHead: 'المهام الشهرية المتدرجة',
        missionsPoolNote: 'إجمالي XP المتاح هذا الشهر: 600+ XP',
        m1Title: 'التحديات المكتملة',
        m1Prog: 'التقدم: 6 من 8',
        m2Title: 'الانتصارات',
        m2Prog: 'التقدم: 4 من 5',
        m3Title: 'مواجهة فرق مختلفة',
        m3Prog: 'التقدم: 5 من 6',
        m4Title: 'المشاركة في بطولة واحدة',
        m4Prog: 'اكتملت كل المراحل',
        done: 'مكتمل',
        achievementsHead: 'خزينة الأوسمة والإنجازات الموثقة',
        achFeaturedTag: 'أبرز وسام مفتوح',
        achUnlocked: 'مفتوح',
        achLocked: 'مقفل 4/10',
        zeroTip: 'العب تحدياتك الأولى للوصول إلى الدرع الفضي',
        zeroSub: 'متبقي 1,500 XP لفتح أول درع تنافسي رسمي',
        zeroUnranked: 'غير مصنف بعد هذا الشهر',
        tabStrongest: 'أقوى فريق',
        tabTeams: 'الفرق',
        tabCups: 'البطولات',
        allSports: 'كافة الرياضات',
        aswanCity: 'أسوان',
        seasonRules: 'الموسم التنافسي (شهرين) • الفوز 3 نقاط • التعادل 1 • الخسارة 0',
        zCash: '1–5: جوائز 1,500 ج.م',
        zFree: '6–10: ساعة مجانية',
        zComp: '+11: منطقة المنافسة',
        ptsUnit: 'نقطة',
        egp: 'ج.م',
        missingPodium2Title: 'أصل 3D مفقود (حصة API 429)',
        missingPodium2Desc: 'مطلوب شعار المركز الثاني الفضي بأجنحة بدون نص على خلفية شفافة.',
        strongestTitle: 'بطولة أقوى فريق — VSP الرسمية',
        strongestSub: '4 فرق • 5 لاعبين + حارس • 5 اختبارات مهارية ميدانية',
        cup1: 'كأس النيل الذهبي — أسوان',
        cup2: 'دوري أبطال أسوان وكوم أمبو',
        liveBadge: 'مباشر',
        nov17: '17 نوفمبر',
        teamsLeft16: 'متبقي 16 مكاناً في البطولة',
        prize: 'الجائزة',
        fee: 'الاشتراك',
        start: 'البداية',
        joinNow: 'انضم للبطولة',
        scheduleTitle: 'جدول المباريات المباشرة',
        scheduleNote: 'البطولة مفتوحة للتسجيل — تنطلق القرعة فور اكتمال الفرق',
        publicLocation: 'أسوان • كرة القدم',
        publicBioTitle: 'نبذة عن الفريق',
        publicBioBody: 'فريق كرة قدم تنافسي من أسوان — محافظة أسوان.',
        captain: 'وليد إسماعيل • كابتن الفريق',
        tapInspect: 'اضغط على أي درع أو وسام للمعاينة المكبّرة ثلاثية الأبعاد',
      },
    },
    en: {
      studioTitle: 'VSP Visual Design Studio V3',
      studioSub: '3 Distinct Architectural Directions • AR RTL + EN LTR • Custom 3D Assets (Zero Virtual Coins)',
      compareBtn: 'Compare All 3 + V2',
      modalClose: 'Close Preview',
      nav: { home: 'Home', matches: 'Matches', champions: 'Champions', bookings: 'Bookings', account: 'Account' },
      screens: {
        hero: 'Hero Card',
        my_team: 'My Team (Immortal)',
        missions: 'Monthly Missions',
        achievements: 'Trophy Vault',
        new_zero: 'New Team (0 XP)',
        podium: 'Champions Podium',
        championships: 'Strongest Team & Cups',
        public_profile: 'Public Team Profile',
        vault: '3D Asset Vault',
      },
      dirMeta: {
        a: {
          title: 'Direction A: Obsidian Arena Telemetry (Tactical Command Deck)',
          sub: 'Inspired by eFootball Matchday & EA FC — chamfered corner plates, tunnel spotlight backdrop, hairline telemetry strip & 6-tier ladder.',
          chips: ['18px Chamfer Clip-Path', 'Stadium Tunnel Hero', '4-Cell Telemetry Strip', 'Strict #9FDF02 CTA'],
        },
        b: {
          title: 'Direction B: Heraldic Championship Glass (Regalia Trophy Vault)',
          sub: 'Inspired by League of Legends Regalia — floating crest breaking frame borders, radial spotlight & vaulted museum pedestals.',
          chips: ['Floating Crest Overflow', 'Focused Radial Spotlight', '3-Tier Architectural Podium', 'Vault Display Cases'],
        },
        c: {
          title: 'Direction C: Kinetic Matchday Editorial (PS5 Trophy Hub)',
          sub: 'Inspired by PlayStation Trophy Hub & Broadcast UI — 28° diagonal pitch mesh, split featured lead card & dense row standings.',
          chips: ['28° Diagonal Pitch Mesh', 'Split Lead Podium', 'PS5 Trophy Rows', 'High-Contrast Standings'],
        },
        compare: {
          title: 'Side-by-Side Comparison: V2 Baseline vs V3 Proposals (A / B / C)',
          sub: '4-column alignment showing the exact structural jump from rejected V2 refresh to all 3 proposed V3 architectures.',
          chips: ['V2 Baseline Capture', 'Dir A • Arena', 'Dir B • Heraldic', 'Dir C • Editorial'],
        },
      },
      labels: {
        profile: 'Profile',
        myTeam: 'My Team',
        champions: 'Champions',
        teamProfile: 'Team Profile',
        playerName: 'Kareem Khaled',
        playerPos: 'Position: CM',
        teamImmortal: 'Ahly Aswan Immortal QA',
        teamZero: 'Rising Falcon QA',
        teamOther: 'Nuba Stars',
        immortalAr: 'Immortal',
        legendaryAr: 'Legendary',
        noShieldAr: 'Unranked',
        season1: 'Season 1 • 2027 Pre-Launch',
        seasonXp: 'Season XP',
        cumXp: 'Lifetime',
        championships: 'Titles',
        wins: 'Wins',
        winPct: 'Win %',
        streak: 'Streak',
        members: 'Squad',
        rankPts: 'Rank Pts',
        shareCard: 'Share Team Card',
        accountSection: 'Quick Account',
        editProfile: 'Edit Player Profile',
        editProfileSub: 'Update name, phone number, position and avatar',
        openMyTeam: 'Manage My Team & Missions',
        openMyTeamSub: 'Inspect shield tier, vault badges and monthly targets',
        maxRankReached: 'Highest Season Tier Reached',
        weightedCond: 'Immortal Req (Weighted)',
        totalChall: 'Total Challenges: 70',
        monthlyStanding: 'Monthly Standing (2026-11)',
        recordText: '11W • 1D • 1L',
        vspSpecialGift: 'VSP Immortal Exclusive Reward',
        giftStatus: 'Preparing',
        giftBody: 'Your squad qualified in Immortal Tier for an official VSP Team Kit. Select player sizes below.',
        playerSize: 'Kareem Khaled • Size L',
        freeHourTitle: 'Monthly Champion Free Hours',
        freeHourMeta: 'Redeemable at any Aswan pitch with zero expiry',
        bookNow: 'Book Pitch',
        missionsHead: 'Tiered Monthly Missions',
        missionsPoolNote: 'Season Bonus Available: 600+ XP',
        m1Title: 'Completed Challenges',
        m1Prog: 'Progress: 6 of 8',
        m2Title: 'Official Match Wins',
        m2Prog: 'Progress: 4 of 5',
        m3Title: 'Face Distinct Rivals',
        m3Prog: 'Progress: 5 of 6',
        m4Title: 'Championship Entry',
        m4Prog: 'All stages completed',
        done: 'Done',
        achievementsHead: 'Verified Achievement & Trophy Vault',
        achFeaturedTag: 'Featured Unlocked Trophy',
        achUnlocked: 'Unlocked',
        achLocked: 'Locked 4/10',
        zeroTip: 'Play your first matches to unlock Silver Shield',
        zeroSub: '1,500 XP remaining to unlock first competitive shield',
        zeroUnranked: 'Unranked this month yet',
        tabStrongest: 'Strongest Team',
        tabTeams: 'Teams',
        tabCups: 'Championships',
        allSports: 'All Sports',
        aswanCity: 'Aswan',
        seasonRules: 'Bi-Monthly Season • Win 3 pts • Draw 1 • Loss 0',
        zCash: '1–5: 1,500 EGP Pool',
        zFree: '6–10: Free Hour',
        zComp: '11+: Competition',
        ptsUnit: 'pts',
        egp: 'EGP',
        missingPodium2Title: '3D Asset Pending (Quota 429)',
        missingPodium2Desc: 'Needs clean #2 Silver Winged Podium crest (no baked text, soccer emblem).',
        strongestTitle: 'Strongest Team Official Championship',
        strongestSub: '4 Teams • 5 Players + GK • 5 Field Skill Trials',
        cup1: 'Golden Nile Cup — Aswan',
        cup2: 'Aswan & Kom Ombo Champions League',
        liveBadge: 'Live',
        nov17: '17 Nov',
        teamsLeft16: '16 Squad Slots Remaining',
        prize: 'Prize',
        fee: 'Entry',
        start: 'Kickoff',
        joinNow: 'Join Championship',
        scheduleTitle: 'Live Match Schedule',
        scheduleNote: 'Bracket generates automatically once 16 squads lock in',
        publicLocation: 'Aswan • Football',
        publicBioTitle: 'Club Bio',
        publicBioBody: 'Competitive 6v6 & 5v5 football squad representing Aswan Governorate.',
        captain: 'Waleed Ismail • Head Captain',
        tapInspect: 'Click any 3D shield or achievement to open sculpted inspection preview',
      },
    },
  };

  const BASELINE_MAP = {
    hero: './baseline/after_android_team_card_hero_ar.png',
    my_team: './baseline/after_android_my_team_immortal_ar.png',
    missions: './baseline/after_android_my_team_missions_ar.png',
    achievements: './baseline/after_android_my_team_rewards_achievements_ar.png',
    new_zero: './baseline/after_android_my_team_new_zero_ar.png',
    podium: './baseline/after_android_champions_podium_ar.png',
    championships: './baseline/after_android_strongest_team_ar.png',
    public_profile: './baseline/after_android_team_profile_public_ar.png',
  };

  const TIERS = [
    { id: 'silver', xp: '1,500', img: './assets/shield_silver.png', ar: 'الفضي', en: 'Silver' },
    { id: 'gold', xp: '3,000', img: './assets/shield_gold.png', ar: 'الذهبي', en: 'Gold' },
    { id: 'diamond', xp: '5,000', img: './assets/shield_diamond.png', ar: 'الماسي', en: 'Diamond' },
    { id: 'elite', xp: '8,000', img: './assets/shield_elite.png', ar: 'النخبة', en: 'Elite' },
    { id: 'legendary', xp: '12,000', img: './assets/shield_legendary.png', ar: 'الأسطوري', en: 'Legendary' },
    { id: 'immortal', xp: '15,000+', img: './assets/shield_immortal.png', ar: 'الخالد', en: 'Immortal' },
  ];

  const ASSETS_REGISTER = [
    { name: 'Shield 01 — Silver (V3 Falcon Crest)', file: './assets/shield_silver.png', role: 'Tier 1 • 1,500 XP', ok: true },
    { name: 'Shield 02 — Gold (24k Obsidian)', file: './assets/shield_gold.png', role: 'Tier 2 • 3,000 XP', ok: true },
    { name: 'Shield 03 — Diamond (Ice Crystal)', file: './assets/shield_diamond.png', role: 'Tier 3 • 5,000 XP', ok: true },
    { name: 'Shield 04 — Elite (Amethyst Carbon)', file: './assets/shield_elite.png', role: 'Tier 4 • 8,000 XP', ok: true },
    { name: 'Shield 05 — Legendary (Phoenix Ember)', file: './assets/shield_legendary.png', role: 'Tier 5 • 12,000 XP', ok: true },
    { name: 'Shield 06 — Immortal (Faceted Titan)', file: './assets/shield_immortal.png', role: 'Tier 6 • 15,000+ & 60 Weighted', ok: true },
    { name: 'Championship Grand Trophy (V3)', file: './assets/trophy_championship.png', role: 'Official Cups & #1 Champion', ok: true },
    { name: 'Strongest Team Challenge Trophy (V3)', file: './assets/trophy_strongest_team.png', role: 'Strongest Team 5-Trial Hub', ok: true },
    { name: 'Podium #1 Royal Crown (V3)', file: './assets/podium_crown_1st.png', role: 'Monthly Ranking Rank #1', ok: true },
    { name: 'Podium #2 Silver Wing Crest', file: '', role: 'MISSING / BLOCKED HTTP 429 (Rejected text+eggball draft)', ok: false },
    { name: 'Podium #3 Bronze Laurel Hex (V3)', file: './assets/podium_bronze_3rd.png', role: 'Monthly Ranking Rank #3', ok: true },
    { name: 'Achievement — Champion Crest', file: './assets/badge_champion.png', role: 'Tournament Champion Badge', ok: true },
    { name: 'Achievement — Win Streak Core', file: './assets/badge_streak.png', role: '3-Win & Streak Series', ok: true },
    { name: 'Achievement — Rival Match Crest', file: './assets/badge_rival.png', role: '5+ Distinct Rivals Faced', ok: true },
    { name: 'Achievement — Vault Locked Lock', file: './assets/badge_locked.png', role: 'Locked Progression State', ok: true },
    { name: 'Arena Tunnel Stadium Backdrop', file: './assets/campaign_arena_hero.jpg', role: 'Direction A Hero Atmosphere', ok: true },
  ];

  function openModal(img, title, desc) {
    document.getElementById('modalMediaSlot').innerHTML = `<img src="${img}" alt="${title}" />`;
    document.getElementById('modalTitle').textContent = title;
    document.getElementById('modalDesc').textContent = desc;
    document.getElementById('inspectModal').classList.add('open');
  }

  function renderTierLadder(currentId = 'immortal', isZero = false) {
    const t = I18N[state.lang];
    return `
      <div class="tier-ladder">
        ${TIERS.map((tier) => {
          const isCur = !isZero && tier.id === currentId;
          const isDone = !isZero && TIERS.findIndex((x) => x.id === tier.id) <= TIERS.findIndex((x) => x.id === currentId);
          return `
            <div class="ladder-node ${isDone ? 'done' : ''} ${isCur ? 'current' : ''}"
                 data-inspect-img="${tier.img}"
                 data-inspect-title="${state.lang === 'ar' ? tier.ar : tier.en} (${tier.xp} XP)"
                 data-inspect-desc="${t.labels.tapInspect}">
              <img src="${tier.img}" alt="${tier.id}" />
              <span>${state.lang === 'ar' ? tier.ar : tier.en}</span>
            </div>
          `;
        }).join('')}
      </div>
    `;
  }

  function renderNav(activeTab) {
    const n = I18N[state.lang].nav;
    const tabs = [
      { id: 'home', label: n.home, ico: SVG_ICONS.home },
      { id: 'matches', label: n.matches, ico: SVG_ICONS.matches },
      { id: 'champions', label: n.champions, ico: SVG_ICONS.champions },
      { id: 'bookings', label: n.bookings, ico: SVG_ICONS.bookings },
      { id: 'account', label: n.account, ico: SVG_ICONS.account },
    ];
    return `
      <div class="phone-bottomnav">
        ${tabs.map((x) => `
          <div class="nav-item ${x.id === activeTab ? 'active' : ''}">
            <div class="nav-dot">${x.ico}</div>
            <span>${x.label}</span>
          </div>
        `).join('')}
      </div>
    `;
  }

  function buildScreenHtml(dir, screenId) {
    const t = I18N[state.lang];
    const L = t.labels;
    let appBarTitle = L.myTeam;
    let activeBottom = 'account';
    let body = '';

    // 1. HERO CARD
    if (screenId === 'hero') {
      appBarTitle = L.profile;
      const tierSubHtml = state.lang === 'ar'
        ? `<span class="a-tier-en">Immortal</span>`
        : `<span class="a-tier-en">TIER 06 // MAX</span>`;

      if (dir === 'a') {
        body = `
          <div class="a-module" style="display:flex;align-items:center;justify-content:space-between;padding:10px 12px;">
            <div>
              <div style="font-size:14px;font-weight:800;">${L.playerName}</div>
              <div style="font-size:11px;font-weight:700;color:var(--vsp-green);">${L.playerPos}</div>
            </div>
            <div style="width:40px;height:40px;border-radius:10px;border:1.5px solid var(--vsp-green);display:grid;place-items:center;font-weight:900;color:var(--vsp-green);">K</div>
          </div>

          <section class="a-arena-hero">
            <div class="a-arena-bg" style="background-image:url('./assets/campaign_arena_hero.jpg');"></div>
            <div class="a-arena-scrim"></div>
            <div class="a-arena-content">
              <div class="a-telemetry-top">
                <span class="a-season-code">VSP IMMORTAL // S01</span>
                <span class="egp-badge num-en"><span class="bidi-ltr">#4</span> • ${L.championships}: 2</span>
              </div>
              <div class="a-hero-stage">
                <div class="a-shield-pedestal" data-inspect-img="./assets/shield_immortal.png" data-inspect-title="${L.immortalAr}" data-inspect-desc="15,850 XP • 64/60 Weighted Challenges">
                  <img src="./assets/shield_immortal.png" alt="Immortal Shield" />
                </div>
                <div class="a-hero-data">
                  <div class="a-team-name">${L.teamImmortal}</div>
                  <div class="a-tier-headline">
                    <span class="a-tier-label">${L.immortalAr}</span>
                    ${tierSubHtml}
                  </div>
                  <div class="a-xp-hero-row">
                    <span class="a-xp-big">15,850</span>
                    <span class="a-xp-unit">SEASON XP</span>
                  </div>
                </div>
              </div>
              <div class="a-telemetry-strip">
                <div class="a-tel-cell"><div class="a-tel-val">85%</div><div class="a-tel-lbl">${L.winPct}</div></div>
                <div class="a-tel-cell"><div class="a-tel-val">11</div><div class="a-tel-lbl">${L.wins}</div></div>
                <div class="a-tel-cell"><div class="a-tel-val" style="color:var(--tier-immortal);">4</div><div class="a-tel-lbl">${L.streak}</div></div>
                <div class="a-tel-cell"><div class="a-tel-val">2</div><div class="a-tel-lbl">${L.championships}</div></div>
              </div>
              ${renderTierLadder('immortal')}
            </div>
          </section>

          <button class="vsp-cta">${L.shareCard}</button>

          <div style="font-size:12px;font-weight:800;color:var(--text-secondary);margin-top:4px;">${L.accountSection}</div>
          <div class="account-anchor-row">
            <div><div style="font-size:12.5px;font-weight:800;">${L.editProfile}</div><div style="font-size:10px;color:var(--text-secondary);">${L.editProfileSub}</div></div>
            <span class="meta-chip">‹</span>
          </div>
          <div class="account-anchor-row">
            <div><div style="font-size:12.5px;font-weight:800;">${L.openMyTeam}</div><div style="font-size:10px;color:var(--text-secondary);">${L.openMyTeamSub}</div></div>
            <span class="meta-chip gold">3D</span>
          </div>
        `;
      } else if (dir === 'b') {
        body = `
          <div class="b-glass-card" style="display:flex;align-items:center;justify-content:space-between;padding:10px 14px;">
            <div>
              <div style="font-size:14px;font-weight:800;">${L.playerName}</div>
              <div style="font-size:11px;font-weight:700;color:var(--vsp-green);">${L.playerPos}</div>
            </div>
            <div style="width:42px;height:42px;border-radius:50%;border:2px solid rgba(255,224,130,0.5);display:grid;place-items:center;font-weight:900;color:var(--tier-immortal);">K</div>
          </div>

          <section class="b-crest-stage">
            <div class="b-floating-crest" data-inspect-img="./assets/shield_immortal.png" data-inspect-title="${L.immortalAr}" data-inspect-desc="15,850 XP • Season 01">
              <img src="./assets/shield_immortal.png" alt="Immortal Crest" />
            </div>
            <span class="b-regalia-chip">${state.lang === 'ar' ? `${L.immortalAr} • Immortal` : 'Immortal Tier • Rank #4'}</span>
            <h2 class="b-team-title">${L.teamImmortal}</h2>
            <div style="margin-top:6px;font-family:var(--font-en);font-size:23px;font-weight:900;color:var(--tier-immortal);" class="bidi-ltr">15,850 XP</div>
            <div class="b-metric-orbs">
              <div class="b-orb-tile"><div class="b-orb-val">85%</div><div class="b-orb-lbl">${L.winPct}</div></div>
              <div class="b-orb-tile"><div class="b-orb-val">11</div><div class="b-orb-lbl">${L.wins}</div></div>
              <div class="b-orb-tile"><div class="b-orb-val">4</div><div class="b-orb-lbl">${L.streak}</div></div>
            </div>
            ${renderTierLadder('immortal')}
          </section>

          <button class="vsp-cta">${L.shareCard}</button>

          <div class="account-anchor-row" style="border-radius:18px;">
            <div><div style="font-size:12.5px;font-weight:800;">${L.editProfile}</div><div style="font-size:10px;color:var(--text-secondary);">${L.editProfileSub}</div></div>
            <span class="meta-chip">‹</span>
          </div>
          <div class="account-anchor-row" style="border-radius:18px;">
            <div><div style="font-size:12.5px;font-weight:800;">${L.openMyTeam}</div><div style="font-size:10px;color:var(--text-secondary);">${L.openMyTeamSub}</div></div>
            <span class="meta-chip gold">3D</span>
          </div>
        `;
      } else {
        body = `
          <div class="c-panel" style="display:flex;align-items:center;justify-content:space-between;">
            <div>
              <div style="font-size:14px;font-weight:800;">${L.playerName}</div>
              <div style="font-size:11px;color:var(--vsp-green);font-weight:700;">${L.playerPos}</div>
            </div>
            <span class="egp-badge bidi-ltr">#4 • 15,850 XP</span>
          </div>

          <section class="c-editorial-banner">
            <div class="c-banner-top">
              <div class="c-split-crest" data-inspect-img="./assets/shield_immortal.png" data-inspect-title="${L.immortalAr}" data-inspect-desc="15,850 XP">
                <img src="./assets/shield_immortal.png" alt="Immortal" />
                <div>
                  <div style="font-size:10px;color:var(--tier-immortal);font-weight:800;">${L.season1}</div>
                  <div style="font-size:17px;font-weight:900;margin-top:2px;">${L.teamImmortal}</div>
                  <div style="font-size:12px;color:var(--text-secondary);margin-top:2px;">${L.immortalAr} • ${L.championships}: 2</div>
                </div>
              </div>
            </div>
            <div class="c-kpi-ribbon">
              <div class="c-kpi-item"><div class="c-kpi-num" style="color:var(--tier-immortal);">15,850</div><div class="c-kpi-sub">${L.seasonXp}</div></div>
              <div class="c-kpi-item"><div class="c-kpi-num bidi-ltr">85% • 11</div><div class="c-kpi-sub">${L.winPct} / ${L.wins}</div></div>
              <div class="c-kpi-item"><div class="c-kpi-num" style="color:var(--tier-gold);">4</div><div class="c-kpi-sub">${L.streak}</div></div>
            </div>
            <div style="padding:0 10px 10px;">${renderTierLadder('immortal')}</div>
          </section>

          <button class="vsp-cta">${L.shareCard}</button>

          <div class="account-anchor-row">
            <div><div style="font-size:12.5px;font-weight:800;">${L.editProfile}</div><div style="font-size:10px;color:var(--text-secondary);">${L.editProfileSub}</div></div>
            <span class="meta-chip">‹</span>
          </div>
          <div class="account-anchor-row">
            <div><div style="font-size:12.5px;font-weight:800;">${L.openMyTeam}</div><div style="font-size:10px;color:var(--text-secondary);">${L.openMyTeamSub}</div></div>
            <span class="meta-chip gold">3D</span>
          </div>
        `;
      }
    }

    // 2. MY TEAM (IMMORTAL)
    else if (screenId === 'my_team') {
      appBarTitle = L.myTeam;
      const tierLine = state.lang === 'ar' ? `${L.immortalAr} (Immortal)` : 'Immortal Tier';
      body = `
        <div class="team-pills-bar">
          <div class="team-switch-pill active">${L.teamImmortal} ✓</div>
          <div class="team-switch-pill">${L.teamZero}</div>
        </div>
        ${dir === 'a' ? `
          <section class="a-arena-hero">
            <div class="a-arena-bg" style="background-image:url('./assets/campaign_arena_hero.jpg');"></div>
            <div class="a-arena-scrim"></div>
            <div class="a-arena-content">
              <div class="a-telemetry-top">
                <span class="a-season-code">${L.season1}</span>
                <span class="egp-badge num-en"><span class="bidi-ltr">#4</span> • 34 ${L.ptsUnit}</span>
              </div>
              <div class="a-hero-stage">
                <div class="a-shield-pedestal" data-inspect-img="./assets/shield_immortal.png" data-inspect-title="${tierLine}" data-inspect-desc="15,850 XP • 64/60">
                  <img src="./assets/shield_immortal.png" alt="Immortal" />
                </div>
                <div class="a-hero-data">
                  <div class="a-tier-label" style="font-size:18.5px;">${tierLine}</div>
                  <div class="a-xp-hero-row"><span class="a-xp-big">15,850</span><span class="a-xp-unit">XP</span></div>
                  <div style="font-size:11px;color:var(--text-secondary);margin-top:4px;">${L.cumXp}: <span class="bidi-ltr num-en">28,400 XP</span></div>
                  <div style="font-size:11px;color:var(--tier-silver);margin-top:2px;">${L.recordText}</div>
                </div>
              </div>
              <div class="a-prog-panel">
                <div class="a-prog-row"><span>${L.maxRankReached}</span><span class="num-en bidi-ltr" style="color:var(--tier-immortal);">15,850 XP</span></div>
                <div class="a-track"><div class="a-fill" style="width:100%;"></div></div>
                <div class="a-prog-row" style="margin-top:8px;"><span>${L.weightedCond}</span><span class="num-en bidi-ltr" style="color:#38BDF8;">64 / 60</span></div>
                <div class="a-track"><div class="a-fill diamond" style="width:100%;"></div></div>
              </div>
            </div>
          </section>
        ` : dir === 'b' ? `
          <section class="b-crest-stage" style="padding-top:70px;">
            <div class="b-floating-crest" data-inspect-img="./assets/shield_immortal.png" data-inspect-title="${tierLine}" data-inspect-desc="15,850 XP">
              <img src="./assets/shield_immortal.png" alt="Immortal" />
            </div>
            <span class="b-regalia-chip">${L.season1}</span>
            <h2 class="b-team-title">${tierLine}</h2>
            <div style="font-size:12px;color:var(--text-secondary);margin-top:4px;">${L.seasonXp}: <strong class="num-en" style="color:#fff;">15,850</strong> • ${L.cumXp}: <span class="num-en">28,400</span></div>
            <div class="b-metric-orbs">
              <div class="b-orb-tile"><div class="b-orb-val" style="color:#38BDF8;">11</div><div class="b-orb-lbl">${L.wins}</div></div>
              <div class="b-orb-tile"><div class="b-orb-val" style="color:var(--tier-immortal);">2</div><div class="b-orb-lbl">${L.championships}</div></div>
              <div class="b-orb-tile"><div class="b-orb-val bidi-ltr" style="color:var(--tier-gold);">#4 • 34</div><div class="b-orb-lbl">${L.rankPts}</div></div>
            </div>
            <div style="margin-top:12px;text-align:start;font-size:11px;">
              <div class="a-prog-row"><span>${L.weightedCond}</span><span class="num-en bidi-ltr" style="color:var(--tier-immortal);">64 / 60</span></div>
              <div class="a-track"><div class="a-fill" style="width:100%;"></div></div>
            </div>
          </section>
        ` : `
          <section class="c-editorial-banner">
            <div class="c-banner-top">
              <div class="c-split-crest">
                <img src="./assets/shield_immortal.png" alt="Immortal" />
                <div>
                  <span class="egp-badge bidi-ltr">#4 • 34 ${L.ptsUnit}</span>
                  <div style="font-size:18px;font-weight:900;margin-top:4px;">${tierLine}</div>
                  <div style="font-size:11px;color:var(--text-secondary);">${L.season1}</div>
                </div>
              </div>
            </div>
            <div class="c-kpi-ribbon">
              <div class="c-kpi-item"><div class="c-kpi-num" style="color:var(--tier-immortal);">15,850</div><div class="c-kpi-sub">${L.seasonXp}</div></div>
              <div class="c-kpi-item"><div class="c-kpi-num bidi-ltr" style="color:#38BDF8;">64 / 60</div><div class="c-kpi-sub">${L.weightedCond}</div></div>
              <div class="c-kpi-item"><div class="c-kpi-num">28,400</div><div class="c-kpi-sub">${L.cumXp}</div></div>
            </div>
          </section>
        `}

        <div class="${dir === 'a' ? 'a-module' : dir === 'b' ? 'b-glass-card' : 'c-panel'}" style="border-color:rgba(255,224,130,0.34);">
          <div style="display:flex;align-items:center;gap:10px;margin-bottom:8px;">
            <img src="./assets/podium_crown_1st.png" style="width:34px;height:34px;object-fit:contain;" />
            <div>
              <div style="font-size:13px;font-weight:800;">${L.vspSpecialGift}</div>
              <div style="font-size:10.5px;color:var(--tier-immortal);">${L.giftStatus}</div>
            </div>
          </div>
          <p style="font-size:11.5px;color:var(--text-secondary);line-height:1.45;margin-bottom:8px;">${L.giftBody}</p>
          <div style="background:rgba(0,0,0,0.35);border:1px solid var(--border-subtle);border-radius:8px;padding:8px 10px;font-size:11.5px;display:flex;justify-content:space-between;">
            <span>${L.playerSize}</span><span>▾</span>
          </div>
        </div>

        <div class="${dir === 'a' ? 'a-module' : dir === 'b' ? 'b-glass-card' : 'c-panel'}" style="display:flex;align-items:center;justify-content:space-between;gap:10px;">
          <div>
            <div style="font-size:12.5px;font-weight:800;">${L.freeHourTitle}</div>
            <div style="font-size:10.5px;color:var(--text-secondary);margin-top:2px;">${L.freeHourMeta}</div>
          </div>
          <button class="vsp-cta compact">${L.bookNow}</button>
        </div>
      `;
    }

    // 3. MISSIONS
    else if (screenId === 'missions') {
      appBarTitle = L.missionsHead;
      const missions = [
        { title: L.m1Title, prog: L.m1Prog, xp: '+250 XP', cls: 'cyan', done: 6, total: 8, img: './assets/badge_champion.png' },
        { title: L.m2Title, prog: L.m2Prog, xp: '+200 XP', cls: 'amber', done: 4, total: 5, img: './assets/badge_streak.png' },
        { title: L.m3Title, prog: L.m3Prog, xp: '+150 XP', cls: 'purple', done: 5, total: 6, img: './assets/badge_rival.png' },
        { title: L.m4Title, prog: L.m4Prog, xp: L.done, cls: 'done', done: 1, total: 1, img: './assets/trophy_championship.png' },
      ];
      body = `
        <div class="${dir === 'a' ? 'a-module' : dir === 'b' ? 'b-glass-card' : 'c-panel'}">
          <div class="a-module-head">
            <div>
              <h3>${L.missionsHead}</h3>
              <div style="font-size:10.5px;color:var(--tier-immortal);margin-top:2px;">${L.missionsPoolNote}</div>
            </div>
            <span class="egp-badge num-en bidi-ltr">2026-11</span>
          </div>
          <div style="display:flex;flex-direction:column;gap:10px;">
            ${missions.map((m) => `
              <div class="mission-item">
                <div class="mission-top">
                  <div class="mission-meta">
                    <img class="mission-icon-img" src="${m.img}" alt="" />
                    <div>
                      <div style="font-size:12.5px;font-weight:800;">${m.title}</div>
                      <div style="font-size:10.5px;color:var(--text-secondary);">${m.prog}</div>
                    </div>
                  </div>
                  <span class="xp-pill ${m.cls} bidi-ltr">${m.xp}</span>
                </div>
                ${m.total > 1 ? `
                  <div class="seg-bar steps-${m.total}">
                    ${Array.from({ length: m.total }, (_, i) => `<div class="seg-cell ${i < m.done ? 'on ' + m.cls : ''}"></div>`).join('')}
                  </div>
                ` : `
                  <div class="seg-bar" style="grid-template-columns:1fr;"><div class="seg-cell on gold"></div></div>
                `}
              </div>
            `).join('')}
          </div>
        </div>
      `;
    }

    // 4. ACHIEVEMENTS TROPHY VAULT (3 DISTINCT ARCHITECTURES!)
    else if (screenId === 'achievements') {
      appBarTitle = L.achievementsHead;
      const cards = [
        { img: './assets/badge_champion.png', title: state.lang === 'ar' ? 'بطل البطولات' : 'Cup Champion', desc: state.lang === 'ar' ? 'التتويج بلقب بطولة رسمية معتمدة' : 'Win an official VSP championship', on: true },
        { img: './assets/shield_immortal.png', title: state.lang === 'ar' ? 'درع الخالدين' : 'Immortal Tier', desc: state.lang === 'ar' ? '15,000 نقطة خبرة و 60 تحدياً موزوناً' : '15,000 XP + 60 Weighted Challenges', on: true },
        { img: './assets/badge_streak.png', title: state.lang === 'ar' ? 'سلسلة 3 انتصارات' : '3-Win Streak', desc: state.lang === 'ar' ? 'الفوز في 3 مباريات رسمية متتالية' : '3 consecutive official wins', on: true },
        { img: './assets/badge_rival.png', title: state.lang === 'ar' ? 'مواجهة 5 فرق مختلفة' : '5 Distinct Rivals', desc: state.lang === 'ar' ? 'خوض مباريات ضد 5 فرق مختلفة' : 'Face 5 unique rival squads', on: true },
        { img: './assets/badge_locked.png', title: state.lang === 'ar' ? 'سلسلة 10 انتصارات' : '10-Win Streak', desc: state.lang === 'ar' ? '10 انتصارات رسمية متتالية بدون هزيمة' : '10 unbeaten wins in a row', on: false },
      ];

      if (dir === 'b') {
        const feat = cards[1];
        const rest = [cards[0], cards[2], cards[3], cards[4]];
        body = `
          <div class="b-glass-card">
            <div class="a-module-head">
              <h3>${L.achievementsHead}</h3>
              <span class="egp-badge num-en bidi-ltr">4 / 5</span>
            </div>
            <div class="b-spotlight-trophy" data-inspect-img="${feat.img}" data-inspect-title="${feat.title}" data-inspect-desc="${feat.desc}">
              <img src="${feat.img}" alt="${feat.title}" />
              <div>
                <span class="b-regalia-chip" style="font-size:9.5px;padding:2px 8px;">${L.achFeaturedTag}</span>
                <div style="font-size:15px;font-weight:900;margin-top:4px;">${feat.title}</div>
                <div style="font-size:11px;color:var(--text-secondary);margin-top:2px;">${feat.desc}</div>
              </div>
            </div>
            <div class="trophy-grid">
              ${rest.map((c) => `
                <div class="trophy-card ${c.on ? 'unlocked' : 'locked'}" data-inspect-img="${c.img}" data-inspect-title="${c.title}" data-inspect-desc="${c.desc}">
                  <span class="trophy-status ${c.on ? 'on' : 'off'}">${c.on ? L.achUnlocked : L.achLocked}</span>
                  <img src="${c.img}" alt="${c.title}" />
                  <div class="trophy-title">${c.title}</div>
                  <div class="trophy-desc">${c.desc}</div>
                </div>
              `).join('')}
            </div>
          </div>
        `;
      } else if (dir === 'c') {
        body = `
          <div class="c-panel">
            <div class="a-module-head">
              <h3>${L.achievementsHead}</h3>
              <span class="egp-badge num-en bidi-ltr">4 / 5</span>
            </div>
            <div style="display:flex;flex-direction:column;gap:8px;">
              ${cards.map((c) => `
                <div class="c-trophy-row ${c.on ? 'unlocked' : ''}" data-inspect-img="${c.img}" data-inspect-title="${c.title}" data-inspect-desc="${c.desc}">
                  <div style="display:flex;align-items:center;gap:10px;">
                    <img src="${c.img}" alt="${c.title}" style="${c.on ? '' : 'opacity:0.6;filter:grayscale(0.5);'}" />
                    <div>
                      <div style="font-size:12.5px;font-weight:800;">${c.title}</div>
                      <div style="font-size:10.5px;color:var(--text-secondary);">${c.desc}</div>
                    </div>
                  </div>
                  <span class="trophy-status ${c.on ? 'on' : 'off'}" style="position:static;flex-shrink:0;">${c.on ? L.achUnlocked : L.achLocked}</span>
                </div>
              `).join('')}
            </div>
          </div>
        `;
      } else {
        body = `
          <div class="a-module">
            <div class="a-module-head">
              <h3>${L.achievementsHead}</h3>
              <span class="egp-badge num-en bidi-ltr">4 / 5</span>
            </div>
            <div class="trophy-grid">
              ${cards.map((c) => `
                <div class="trophy-card ${c.on ? 'unlocked' : 'locked'}" data-inspect-img="${c.img}" data-inspect-title="${c.title}" data-inspect-desc="${c.desc}">
                  <span class="trophy-status ${c.on ? 'on' : 'off'}">${c.on ? L.achUnlocked : L.achLocked}</span>
                  <img src="${c.img}" alt="${c.title}" />
                  <div class="trophy-title">${c.title}</div>
                  <div class="trophy-desc">${c.desc}</div>
                </div>
              `).join('')}
            </div>
          </div>
        `;
      }
    }

    // 5. NEW TEAM 0 XP
    else if (screenId === 'new_zero') {
      appBarTitle = L.myTeam;
      const targetLine = state.lang === 'ar' ? 'بدون درع ⬅ الفضي' : 'Unranked ➔ Silver';
      body = `
        <div class="team-pills-bar">
          <div class="team-switch-pill active">${L.teamZero} ✓</div>
          <div class="team-switch-pill">${L.teamImmortal}</div>
        </div>
        ${dir === 'a' ? `
          <section class="a-arena-hero tier-empty">
            <div class="a-arena-bg" style="background-image:url('./assets/campaign_arena_hero.jpg');opacity:0.16;"></div>
            <div class="a-arena-scrim"></div>
            <div class="a-arena-content">
              <div class="a-telemetry-top">
                <span class="a-season-code" style="color:var(--tier-silver);border-color:var(--tier-silver);background:rgba(203,213,225,0.1);">${L.season1}</span>
                <span class="meta-chip bidi-ltr">0 XP</span>
              </div>
              <div class="a-hero-stage">
                <div class="a-shield-pedestal" data-inspect-img="./assets/badge_locked.png" data-inspect-title="${L.noShieldAr}" data-inspect-desc="${L.zeroSub}">
                  <img src="./assets/badge_locked.png" alt="Locked" />
                </div>
                <div class="a-hero-data">
                  <div class="a-team-name">${L.teamZero}</div>
                  <div class="a-tier-headline"><span class="a-tier-label" style="color:var(--tier-silver);">${L.noShieldAr}</span></div>
                  <div style="font-size:11px;color:var(--text-secondary);margin-top:6px;">${L.zeroTip}</div>
                </div>
              </div>
              <div class="a-prog-panel">
                <div class="a-prog-row"><span>${targetLine}</span><span class="num-en bidi-ltr">0 / 1,500 XP</span></div>
                <div class="a-track"><div class="a-fill" style="width:4%;background:var(--tier-silver);"></div></div>
              </div>
              ${renderTierLadder('silver', true)}
            </div>
          </section>
        ` : dir === 'b' ? `
          <section class="b-crest-stage empty" style="padding-top:70px;">
            <div class="b-floating-crest empty"><img src="./assets/badge_locked.png" alt="Locked" /></div>
            <span class="b-regalia-chip" style="color:var(--tier-silver);border-color:rgba(203,213,225,0.3);background:rgba(203,213,225,0.08);">${L.noShieldAr}</span>
            <h2 class="b-team-title">${L.teamZero}</h2>
            <p style="font-size:11.5px;color:var(--text-secondary);margin-top:4px;">${L.zeroSub}</p>
            <div class="b-metric-orbs">
              <div class="b-orb-tile"><div class="b-orb-val">0</div><div class="b-orb-lbl">${L.wins}</div></div>
              <div class="b-orb-tile"><div class="b-orb-val">0</div><div class="b-orb-lbl">${L.championships}</div></div>
              <div class="b-orb-tile"><div class="b-orb-val">1</div><div class="b-orb-lbl">${L.members}</div></div>
            </div>
            ${renderTierLadder('silver', true)}
          </section>
        ` : `
          <section class="c-editorial-banner">
            <div class="c-banner-top" style="background:linear-gradient(120deg, rgba(148,163,184,0.12), #0F1219);">
              <div class="c-split-crest">
                <img src="./assets/badge_locked.png" alt="Locked" />
                <div>
                  <div style="font-size:16px;font-weight:900;">${L.teamZero}</div>
                  <div style="font-size:11px;color:var(--text-secondary);margin-top:2px;">${L.zeroSub}</div>
                </div>
              </div>
            </div>
            <div style="padding:10px 12px;">
              <div class="a-prog-row"><span>${targetLine}</span><span class="num-en bidi-ltr">0 / 1,500 XP</span></div>
              <div class="a-track"><div class="a-fill" style="width:4%;background:var(--tier-silver);"></div></div>
            </div>
          </section>
        `}
        <div class="${dir === 'a' ? 'a-module' : dir === 'b' ? 'b-glass-card' : 'c-panel'}" style="display:flex;align-items:center;justify-content:space-between;gap:10px;">
          <div>
            <div style="font-size:12px;font-weight:800;">${L.monthlyStanding}</div>
            <div style="font-size:11px;color:var(--text-secondary);">${L.zeroUnranked}</div>
          </div>
          <button class="vsp-cta compact">${L.joinNow}</button>
        </div>
      `;
    }

    // 6. CHAMPIONS PODIUM & MONTHLY RANKING (3 ARCHITECTURALLY DIFFERENT PODIUMS!)
    else if (screenId === 'podium') {
      appBarTitle = L.champions;
      activeBottom = 'champions';
      const nile1 = state.lang === 'ar' ? 'نيل النيل' : 'Nile FC';
      const nasr2 = state.lang === 'ar' ? 'نجوم النصر' : 'Nasr Stars';
      const majd3 = state.lang === 'ar' ? 'نيل المجد' : 'Nile Glory';

      const podiumBlock = dir === 'c' ? `
        <div class="c-podium-lead" data-inspect-img="./assets/podium_crown_1st.png" data-inspect-title="#1 ${nile1}" data-inspect-desc="41 ${L.ptsUnit} • 500 ${L.egp}">
          <div style="display:flex;align-items:center;gap:10px;">
            <img src="./assets/podium_crown_1st.png" alt="1st" />
            <div>
              <span class="egp-badge bidi-ltr">#1 LEADER</span>
              <div style="font-size:15px;font-weight:900;margin-top:3px;">${nile1}</div>
            </div>
          </div>
          <div class="pedestal-pts" style="color:var(--tier-immortal);border-color:rgba(255,224,130,0.45);">41 ${L.ptsUnit} • 500 ${L.egp}</div>
        </div>
        <div class="c-podium-subpair">
          <div class="c-subpair-card">
            <div class="missing-3d-spec"><span>MISSING</span><span>429</span></div>
            <div>
              <div class="rank-num" style="color:var(--tier-silver);">#2</div>
              <div style="font-size:12px;font-weight:800;">${nasr2}</div>
              <div style="font-size:10px;color:var(--text-secondary);">37 ${L.ptsUnit}</div>
            </div>
          </div>
          <div class="c-subpair-card" data-inspect-img="./assets/podium_bronze_3rd.png" data-inspect-title="#3 ${majd3}" data-inspect-desc="36 ${L.ptsUnit}">
            <img src="./assets/podium_bronze_3rd.png" alt="3rd" />
            <div>
              <div class="rank-num" style="color:var(--tier-legendary);">#3</div>
              <div style="font-size:12px;font-weight:800;">${majd3}</div>
              <div style="font-size:10px;color:var(--text-secondary);">36 ${L.ptsUnit}</div>
            </div>
          </div>
        </div>
      ` : `
        <section class="podium-stage">
          <div class="pedestal-card rank-3">
            <div class="pedestal-emblem" data-inspect-img="./assets/podium_bronze_3rd.png" data-inspect-title="#3 ${majd3}" data-inspect-desc="36 ${L.ptsUnit} • 250 ${L.egp}">
              <img src="./assets/podium_bronze_3rd.png" alt="3rd" />
            </div>
            <div class="rank-num" style="color:var(--tier-legendary);">#3</div>
            <div class="pedestal-name">${majd3}</div>
            <div class="pedestal-pts">36 ${L.ptsUnit}</div>
          </div>

          <div class="pedestal-card rank-1">
            <div class="pedestal-emblem" style="top:-28px;width:66px;height:66px;" data-inspect-img="./assets/podium_crown_1st.png" data-inspect-title="#1 ${nile1}" data-inspect-desc="41 ${L.ptsUnit} • 500 ${L.egp}">
              <img src="./assets/podium_crown_1st.png" style="width:66px;height:66px;" alt="1st" />
            </div>
            <div class="rank-num" style="color:var(--tier-immortal);font-size:13px;">#1</div>
            <div class="pedestal-name">${nile1}</div>
            <div class="pedestal-pts">41 ${L.ptsUnit} • 500 ${L.egp}</div>
          </div>

          <div class="pedestal-card rank-2">
            <div class="pedestal-emblem" title="${L.missingPodium2Desc}">
              <div class="missing-3d-spec"><span>MISSING 3D</span><span>429 SPEC</span></div>
            </div>
            <div class="rank-num" style="color:var(--tier-silver);">#2</div>
            <div class="pedestal-name">${nasr2}</div>
            <div class="pedestal-pts">37 ${L.ptsUnit}</div>
          </div>
        </section>
      `;

      body = `
        <div class="champ-subtabs">
          <div class="champ-tab">${L.tabStrongest}</div>
          <div class="champ-tab active">${L.tabTeams}</div>
          <div class="champ-tab">${L.tabCups}</div>
        </div>
        <div class="filter-strip">
          <div class="filter-select"><span>${L.allSports}</span><span>▾</span></div>
          <div class="filter-select"><span>${L.aswanCity}</span><span>▾</span></div>
        </div>
        <div style="font-size:10px;color:var(--text-secondary);text-align:center;">${L.seasonRules}</div>
        <div class="zone-legend">
          <div class="zone-chip cash">${L.zCash}</div>
          <div class="zone-chip free">${L.zFree}</div>
          <div class="zone-chip comp">${L.zComp}</div>
        </div>

        ${podiumBlock}

        <div style="font-size:10px;color:#FCA5A5;background:rgba(239,68,68,0.08);border:1px dashed rgba(239,68,68,0.4);padding:7px 10px;border-radius:8px;">
          ⚠ ${L.missingPodium2Title}: ${L.missingPodium2Desc}
        </div>

        <div class="rank-row mine">
          <div class="rank-row-left">
            <strong class="num-en" style="color:var(--tier-immortal);">#4</strong>
            <img class="shield-mini" src="./assets/shield_immortal.png" />
            <div>
              <div style="font-size:12.5px;font-weight:800;">${L.teamImmortal}</div>
              <div style="font-size:10px;color:var(--text-secondary);">${L.recordText} • ${L.aswanCity}</div>
            </div>
          </div>
          <div style="display:flex;align-items:center;gap:6px;">
            <span class="egp-badge">220 ${L.egp}</span>
            <span class="pedestal-pts">34 ${L.ptsUnit}</span>
          </div>
        </div>

        <div class="rank-row">
          <div class="rank-row-left">
            <strong class="num-en">#5</strong>
            <img class="shield-mini" src="./assets/shield_legendary.png" />
            <div>
              <div style="font-size:12.5px;font-weight:800;">${state.lang === 'ar' ? 'نيل كوم أمبو' : 'Kom Ombo Nile'}</div>
              <div style="font-size:10px;color:var(--text-secondary);">${state.lang === 'ar' ? '11 ف • 1 ت • 2 خ' : '11W • 1D • 2L'}</div>
            </div>
          </div>
          <div style="display:flex;align-items:center;gap:6px;">
            <span class="egp-badge">180 ${L.egp}</span>
            <span class="pedestal-pts">34 ${L.ptsUnit}</span>
          </div>
        </div>
      `;
    }

    // 7. STRONGEST TEAM & CHAMPIONSHIPS
    else if (screenId === 'championships') {
      appBarTitle = L.champions;
      activeBottom = 'champions';
      body = `
        <div class="champ-subtabs">
          <div class="champ-tab active">${L.tabStrongest}</div>
          <div class="champ-tab">${L.tabTeams}</div>
          <div class="champ-tab">${L.tabCups}</div>
        </div>
        <section class="champ-hero-card">
          <img src="./assets/trophy_strongest_team.png" alt="Strongest Team" data-inspect-img="./assets/trophy_strongest_team.png" data-inspect-title="${L.strongestTitle}" data-inspect-desc="${L.strongestSub}" />
          <div>
            <div style="font-size:13.5px;font-weight:900;">${L.strongestTitle}</div>
            <div style="font-size:10.5px;color:var(--text-secondary);margin:3px 0 7px;">${L.strongestSub}</div>
            <div style="display:flex;flex-wrap:wrap;gap:4px;">
              <span class="egp-badge bidi-ltr">#1 • 1,400 XP</span>
              <span class="meta-chip bidi-ltr">#2 • 1,100 XP</span>
              <span class="meta-chip bidi-ltr">#3 • 800 XP</span>
              <span class="meta-chip bidi-ltr">#4 • 600 XP</span>
            </div>
          </div>
        </section>

        <section class="champ-hero-card" style="border-color:rgba(159,223,2,0.34);">
          <img src="./assets/trophy_championship.png" alt="Grand Cup" data-inspect-img="./assets/trophy_championship.png" data-inspect-title="${L.cup1}" data-inspect-desc="5,000 ${L.egp} • 500 ${L.egp}" />
          <div>
            <div style="display:flex;justify-content:space-between;align-items:center;gap:6px;">
              <strong style="font-size:13.5px;">${L.cup1}</strong>
              <span class="egp-badge" style="color:var(--vsp-green);border-color:rgba(159,223,2,0.4);">${L.liveBadge}</span>
            </div>
            <div class="champ-metrics-3">
              <div class="champ-metric-box"><small>${L.prize}</small><strong class="num-en">5,000 ${L.egp}</strong></div>
              <div class="champ-metric-box"><small>${L.fee}</small><strong class="num-en">500 ${L.egp}</strong></div>
              <div class="champ-metric-box"><small>${L.start}</small><strong>${L.nov17}</strong></div>
            </div>
          </div>
        </section>

        <div class="${dir === 'a' ? 'a-module' : dir === 'b' ? 'b-glass-card' : 'c-panel'}">
          <div style="margin-bottom:10px;">
            <div style="font-size:13.5px;font-weight:900;">${L.cup2}</div>
            <div style="font-size:11px;color:var(--text-secondary);margin-top:2px;">${L.aswanCity} • ${L.teamsLeft16}</div>
          </div>
          <button class="vsp-cta">${L.joinNow}</button>
        </div>

        <div class="${dir === 'a' ? 'a-module' : dir === 'b' ? 'b-glass-card' : 'c-panel'}" style="opacity:0.86;">
          <div style="font-size:12px;font-weight:800;margin-bottom:3px;">${L.scheduleTitle}</div>
          <div style="font-size:10.5px;color:var(--text-secondary);">${L.scheduleNote}</div>
        </div>
      `;
    }

    // 8. PUBLIC TEAM PROFILE
    else if (screenId === 'public_profile') {
      appBarTitle = L.teamProfile;
      activeBottom = 'champions';
      body = `
        <section class="${dir === 'a' ? 'a-arena-hero tier-legendary' : dir === 'b' ? 'b-crest-stage' : 'c-editorial-banner'}" style="${dir === 'b' ? 'padding-top:70px;' : ''}">
          ${dir === 'b' ? `<div class="b-floating-crest"><img src="./assets/shield_legendary.png" /></div>` : ''}
          ${dir === 'a' ? `
            <div class="a-arena-content">
              <div class="a-telemetry-top"><span class="a-season-code" style="color:var(--tier-legendary);border-color:var(--tier-legendary);">LEGENDARY #7</span><span class="meta-chip">${L.publicLocation}</span></div>
              <div class="a-hero-stage">
                <div class="a-shield-pedestal"><img src="./assets/shield_legendary.png" /></div>
                <div class="a-hero-data">
                  <div class="a-team-name">${L.teamOther}</div>
                  <div class="a-tier-headline"><span class="a-tier-label" style="color:var(--tier-legendary);">${L.legendaryAr}</span></div>
                  <div style="font-size:11.5px;color:var(--text-secondary);margin-top:6px;">79 ${L.ptsUnit} • 26 ${L.wins} • 3 ${L.championships}</div>
                </div>
              </div>
            </div>
          ` : `
            <div style="${dir === 'c' ? 'padding:14px;' : ''}">
              ${dir === 'c' ? `<img src="./assets/shield_legendary.png" style="width:74px;height:74px;display:block;margin:0 auto 8px;" />` : ''}
              <h2 class="b-team-title">${L.teamOther}</h2>
              <div style="font-size:11.5px;color:var(--tier-legendary);font-weight:800;margin-top:3px;">${L.legendaryAr} • <span class="bidi-ltr">#7</span> • ${L.publicLocation}</div>
              <div class="b-metric-orbs" style="margin-top:12px;">
                <div class="b-orb-tile"><div class="b-orb-val" style="color:var(--tier-gold);">79</div><div class="b-orb-lbl">${L.rankPts}</div></div>
                <div class="b-orb-tile"><div class="b-orb-val" style="color:#38BDF8;">26</div><div class="b-orb-lbl">${L.wins}</div></div>
                <div class="b-orb-tile"><div class="b-orb-val">3</div><div class="b-orb-lbl">${L.championships}</div></div>
              </div>
            </div>
          `}
        </section>

        <div class="${dir === 'a' ? 'a-module' : dir === 'b' ? 'b-glass-card' : 'c-panel'}">
          <div style="font-size:12.5px;font-weight:800;margin-bottom:4px;">${L.publicBioTitle}</div>
          <p style="font-size:11.5px;color:var(--text-secondary);">${L.publicBioBody}</p>
        </div>

        <div class="${dir === 'a' ? 'a-module' : dir === 'b' ? 'b-glass-card' : 'c-panel'}" style="display:flex;justify-content:space-between;align-items:center;">
          <span style="font-size:12.5px;font-weight:800;">${L.captain}</span>
          <span class="meta-chip">C</span>
        </div>
      `;
    }

    return `
      <div class="phone-shell">
        <div class="phone-statusbar"><span>6:54</span><span>5G 100%</span></div>
        <div class="phone-appbar">
          <div class="appbar-icon-btn">‹</div>
          <div class="appbar-title">${appBarTitle}</div>
          <div class="appbar-icon-btn">⤴</div>
        </div>
        <div class="phone-scroll">${body}</div>
        ${renderNav(activeBottom)}
      </div>
    `;
  }

  function renderVault() {
    return `
      <section class="vault-grid">
        ${ASSETS_REGISTER.map((a) => `
          <div class="vault-card ${a.ok ? '' : 'missing'}">
            <div class="vault-preview">
              ${a.ok
                ? `<img src="${a.file}" alt="${a.name}" data-inspect-img="${a.file}" data-inspect-title="${a.name}" data-inspect-desc="${a.role}" style="cursor:pointer;" />`
                : `<div class="missing-3d-spec" style="width:92px;height:92px;font-size:10px;"><span>MISSING</span><span>HTTP 429</span></div>`}
            </div>
            <div class="vault-meta">
              <h4>${a.name}</h4>
              <p>${a.role}</p>
            </div>
          </div>
        `).join('')}
      </section>
    `;
  }

  function render() {
    const t = I18N[state.lang];
    document.documentElement.lang = state.lang;
    document.documentElement.dir = state.lang === 'ar' ? 'rtl' : 'ltr';
    document.body.className = `lang-${state.lang} viewport-${state.vp}`;

    document.getElementById('studioTitle').textContent = t.studioTitle;
    document.getElementById('studioSub').textContent = t.studioSub;
    document.getElementById('compareBtn').textContent = t.compareBtn;
    document.getElementById('modalCloseBtn').textContent = t.modalClose;

    document.querySelectorAll('#dirGroup .ctrl-btn').forEach((b) => b.classList.toggle('active', b.dataset.dir === state.dir));
    document.querySelectorAll('#langGroup .ctrl-btn').forEach((b) => b.classList.toggle('active', b.dataset.lang === state.lang));
    document.querySelectorAll('#vpGroup .ctrl-btn').forEach((b) => b.classList.toggle('active', b.dataset.vp === state.vp));

    const nav = document.getElementById('screenNav');
    nav.innerHTML = Object.entries(t.screens)
      .map(([id, label]) => `<button class="scr-tab ${state.screen === id ? 'active' : ''}" data-screen="${id}">${label}</button>`)
      .join('');

    const stage = document.getElementById('studioStage');
    const meta = t.dirMeta[state.dir];
    let stageBody = '';

    if (state.screen === 'vault') {
      stageBody = renderVault();
    } else if (state.dir === 'compare') {
      const baseSrc = BASELINE_MAP[state.screen];
      stageBody = `
        <div class="stage-grid compare-4up">
          ${baseSrc ? `
            <div class="stage-column">
              <div class="col-caption"><span class="col-badge v2">V2 BASELINE</span><span>التصميم الحالي المرفوض</span></div>
              <div class="baseline-frame">
                <img src="${baseSrc}" alt="V2 Baseline" />
                <div class="baseline-note">لقطة حقيقية من التطبيق V2 قبل تعديلات V3</div>
              </div>
            </div>
          ` : ''}
          <div class="stage-column dir-a">
            <div class="col-caption"><span class="col-badge dirA">DIRECTION A</span><span>Obsidian Arena Telemetry</span></div>
            ${buildScreenHtml('a', state.screen)}
          </div>
          <div class="stage-column dir-b">
            <div class="col-caption"><span class="col-badge dirB">DIRECTION B</span><span>Heraldic Championship Glass</span></div>
            ${buildScreenHtml('b', state.screen)}
          </div>
          <div class="stage-column dir-c">
            <div class="col-caption"><span class="col-badge dirC">DIRECTION C</span><span>Kinetic Matchday Editorial</span></div>
            ${buildScreenHtml('c', state.screen)}
          </div>
        </div>
      `;
    } else {
      const baseSrc = BASELINE_MAP[state.screen];
      stageBody = `
        <div class="stage-grid single-view">
          <div class="stage-column dir-${state.dir}">
            <div class="col-caption">
              <span class="col-badge dir${state.dir.toUpperCase()}">DIRECTION ${state.dir.toUpperCase()}</span>
              <span>${t.screens[state.screen]} (${state.vp === 'lg' ? '430px' : '390px'})</span>
            </div>
            ${buildScreenHtml(state.dir, state.screen)}
          </div>
          ${baseSrc ? `
            <div class="stage-column">
              <div class="col-caption"><span class="col-badge v2">CURRENT V2</span><span>الحالي على Android</span></div>
              <div class="baseline-frame">
                <img src="${baseSrc}" alt="Baseline V2" />
                <div class="baseline-note">${t.labels.tapInspect}</div>
              </div>
            </div>
          ` : ''}
        </div>
      `;
    }

    stage.innerHTML = `
      <div class="direction-banner">
        <div>
          <div class="dir-title">${meta.title}</div>
          <div class="dir-sub">${meta.sub}</div>
        </div>
        <div class="dir-pills">
          ${meta.chips.map((c, idx) => `<span class="meta-chip ${idx === 0 ? 'gold' : idx === meta.chips.length - 1 ? 'green' : ''}">${c}</span>`).join('')}
        </div>
      </div>
      ${stageBody}
    `;
  }

  document.addEventListener('click', (e) => {
    const dirBtn = e.target.closest('#dirGroup .ctrl-btn');
    if (dirBtn) { state.dir = dirBtn.dataset.dir; render(); return; }

    const langBtn = e.target.closest('#langGroup .ctrl-btn');
    if (langBtn) { state.lang = langBtn.dataset.lang; render(); return; }

    const vpBtn = e.target.closest('#vpGroup .ctrl-btn');
    if (vpBtn) { state.vp = vpBtn.dataset.vp; render(); return; }

    const scrBtn = e.target.closest('.scr-tab');
    if (scrBtn) { state.screen = scrBtn.dataset.screen; render(); return; }

    const inspectEl = e.target.closest('[data-inspect-img]');
    if (inspectEl) {
      openModal(inspectEl.dataset.inspectImg, inspectEl.dataset.inspectTitle, inspectEl.dataset.inspectDesc);
      return;
    }

    if (e.target.id === 'modalCloseBtn' || e.target.id === 'inspectModal') {
      document.getElementById('inspectModal').classList.remove('open');
    }
  });

  render();
})();
