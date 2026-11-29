(function () {
  const params = new URLSearchParams(window.location.search);
  const state = {
    screen:  params.get('screen')  || 'hero',
    lang:    params.get('lang')    || 'ar',
    vp:      params.get('vp')      || 'sm',
    compare: params.get('compare') || 'ref',
  };

  const SVG = {
    home:      '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 10.5L12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"/></svg>',
    matches:   '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14.5 17.5L3 6V3h3l11.5 11.5M13 19l6-6m-3 3l4 4m-1-5l3-3"/><path d="M9.5 6.5L21 18v3h-3L6.5 9.5"/></svg>',
    champions: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M6 9H4a2 2 0 0 1-2-2V5h4m12 4h2a2 2 0 0 0 2-2V5h-4"/><path d="M6 3h12v7a6 6 0 0 1-12 0V3zm6 13v5m-4 0h8"/></svg>',
    bookings:  '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="4" width="18" height="17" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/></svg>',
    account:   '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="8" r="4"/><path d="M4 20a8 8 0 0 1 16 0"/></svg>',
  };

  /* Bespoke vector club emblems for Top-3 Podium & Strongest Team standings */
  const TEAM_LOGOS = {
    nile: `<svg width="100%" height="100%" viewBox="0 0 36 36"><circle cx="18" cy="18" r="18" fill="#181214"/><path d="M9 10h18v10c0 6-9 10-9 10s-9-4-9-10V10z" fill="#DC2626" stroke="#FFE082" stroke-width="1.5"/><path d="M18 10v20M9 17h18" stroke="#181214" stroke-width="2.5"/></svg>`,
    nasr: `<svg width="100%" height="100%" viewBox="0 0 36 36"><circle cx="18" cy="18" r="18" fill="#0F172A"/><path d="M9 10h18v10c0 6-9 10-9 10s-9-4-9-10V10z" fill="#2563EB" stroke="#CBD5E1" stroke-width="1.5"/><path d="M18 12l2 4.5 4.8.5-3.6 3.2 1 4.8-4.2-2.4-4.2 2.4 1-4.8-3.6-3.2 4.8-.5z" fill="#F8FAFC"/></svg>`,
    majd: `<svg width="100%" height="100%" viewBox="0 0 36 36"><circle cx="18" cy="18" r="18" fill="#17140E"/><path d="M9 10h18v10c0 6-9 10-9 10s-9-4-9-10V10z" fill="#D97706" stroke="#FDE68A" stroke-width="1.5"/><rect x="13" y="13" width="4" height="4" fill="#17140E"/><rect x="19" y="13" width="4" height="4" fill="#17140E"/><rect x="16" y="17" width="4" height="4" fill="#17140E"/></svg>`,
    aswan:`<svg width="100%" height="100%" viewBox="0 0 36 36"><circle cx="18" cy="18" r="18" fill="#1C1917"/><path d="M9 10h18v10c0 6-9 10-9 10s-9-4-9-10V10z" fill="#78716C" stroke="#E7E5E4" stroke-width="1.5"/><circle cx="18" cy="18" r="4" fill="#F59E0B"/></svg>`,
    kima: `<svg width="100%" height="100%" viewBox="0 0 36 36"><circle cx="18" cy="18" r="18" fill="#0F1F1C"/><path d="M9 10h18v10c0 6-9 10-9 10s-9-4-9-10V10z" fill="#0D9488" stroke="#99F6E4" stroke-width="1.5"/><path d="M13 18l5-5 5 5-5 5z" fill="#F8FAFC"/></svg>`,
  };

  const I18N = {
    ar: {
      studioTitle: 'Arena Prestige — الصقل البصري النهائي V3.2',
      studioSub:   'هوية موحدة • شعارات الفرق بالمنصة • خلفيات البطولات • اختبار 320px + RTL/LTR • مقارنة مع المرجع',
      modalClose:  'إغلاق المعاينة',
      nav: { home:'الرئيسية', matches:'المباريات', champions:'الأبطال', bookings:'حجوزاتي', account:'حسابي' },
      screens: {
        hero:         'بطاقة الهيرو',
        my_team:      'فريقي (الخالد)',
        missions:     'المهام الشهرية',
        achievements: 'خزينة الأوسمة',
        new_zero:     'فريق جديد (0 XP)',
        podium:       'منصة الأبطال',
        championships:'أقوى فريق والبطولات',
        public_profile:'ملف فريق عام',
      },
      L: {
        playerName: 'كريم خالد',
        playerPos:  'المركز: CM',
        teamImmortal: 'أهلي أسوان الخالد',
        teamZero:     'فريق الصقر الصاعد',
        teamOther:    'نجوم النوبة',
        immortalAr:   'الخالد',
        legendaryAr:  'الأسطوري',
        noShieldAr:   'بدون درع',
        season1:      'الموسم الأول 2027 • ما قبل الإطلاق',
        seasonXp:     'خبرة الموسم',
        cumXp:        'التراكمية',
        championships:'البطولات',
        wins:         'انتصارات',
        winPct:       'نسبة الفوز',
        streak:       'سلسلة',
        members:      'الأعضاء',
        rankPts:      'نقاط الترتيب',
        shareCard:    'مشاركة بطاقة الفريق',
        editProfile:  'تعديل الملف الشخصي',
        editProfileSub:'تحديث الاسم، رقم الهاتف، المركز وصورة اللاعب',
        openMyTeam:    'إدارة فريقي والمهام',
        openMyTeamSub: 'عرض الدرع، الأوسمة، والمهام الشهرية',
        maxRankReached:'تم الوصول لأعلى رتبة في الموسم',
        weightedCond:  'شرط الخالد (موزونة)',
        recordText:    '11 ف • 1 ت • 1 خ',
        vspSpecialGift:'جائزة خاصة من VSP',
        giftStatus:    'قيد التجهيز',
        giftBody:      'تأهل فريقك في درع الخالدين للحصول على طقم رسمي خاص من VSP. حدد مقاسات اللاعبين.',
        playerSize:    'كريم خالد • المقاس L',
        freeHourTitle: 'جوائز بطل الشهر (ساعات مجانية)',
        freeHourMeta:  'متاحة للاستبدال على أي ملعب في أسوان بدون انتهاء',
        bookNow:       'احجز الآن',
        missionsNav:   'المهام الشهرية',
        missionsSub:   'أهداف الشهر التنافسية',
        missionsPoolNote:'600+ XP متاحة هذا الشهر',
        m1Title:'التحديات المكتملة',    m1Prog:'التقدم: 6 من 8',
        m2Title:'الانتصارات',           m2Prog:'التقدم: 4 من 5',
        m3Title:'مواجهة فرق مختلفة',   m3Prog:'التقدم: 5 من 6',
        m4Title:'المشاركة في بطولة',    m4Prog:'اكتملت كل المراحل',
        done: 'مكتمل',
        achievementsNav: 'خزينة الأوسمة',
        achSummaryText:  '4 من 5 أوسمة موثقة مفتوحة',
        achFeaturedTag:  'أبرز وسام مفتوح',
        achUnlocked:     'مفتوح',
        achLocked:       'مقفل',
        zeroTip:         'العب تحدياتك الأولى للوصول إلى الدرع الفضي',
        zeroSub:         'متبقي 1,500 XP لفتح أول درع تنافسي رسمي',
        zeroUnranked:    'غير مصنف بعد هذا الشهر',
        tabStrongest:'أقوى فريق', tabTeams:'الفرق', tabCups:'البطولات',
        allSports:'كافة الرياضات', aswanCity:'أسوان',
        seasonRules:'الموسم التنافسي (شهرين) • الفوز 3 نقاط • التعادل 1 • الخسارة 0',
        zCash:'1–5: جوائز 1,500 ج.م',
        zFree:'6–10: ساعة مجانية',
        zComp:'11+: منطقة المنافسة',
        ptsUnit:'نقطة', egp:'ج.م',
        strongestTitle:'بطولة أقوى فريق — VSP الرسمية',
        strongestSub:'4 فرق • 5 لاعبين + حارس • 5 اختبارات مهارية',
        stTeamsHead:'الفرق والترتيب الحالي',
        cup1:'كأس النيل الذهبي — أسوان',
        cup2:'دوري أبطال أسوان وكوم أمبو',
        liveBadge:'مباشر', nov17:'17 نوفمبر',
        teamsLeft16:'متبقي 16 مكاناً في البطولة',
        prize:'الجائزة', fee:'الاشتراك', start:'البداية', joinNow:'انضم للبطولة',
        scheduleTitle:'جدول المباريات المباشرة',
        scheduleNote:'البطولة مفتوحة للتسجيل — تنطلق القرعة فور اكتمال الفرق',
        publicLocation:'أسوان • كرة القدم',
        publicBioTitle:'نبذة عن الفريق',
        publicBioBody:'فريق كرة قدم تنافسي من أسوان — محافظة أسوان.',
        captain:'وليد إسماعيل • كابتن الفريق',
        tapInspect:'اضغط على أي درع أو وسام للمعاينة المكبّرة',
        monthlyStanding:'الترتيب الشهري (11-2026)',
      },
    },
    en: {
      studioTitle: 'Arena Prestige — Final Visual Polish V3.2',
      studioSub:   'Unified Identity • Podium Team Logos • Campaign Backdrops • 320px RTL/LTR • Reference Compare',
      modalClose:  'Close Preview',
      nav: { home:'Home', matches:'Matches', champions:'Champions', bookings:'Bookings', account:'Account' },
      screens: {
        hero:         'Hero Card',
        my_team:      'My Team (Immortal)',
        missions:     'Monthly Missions',
        achievements: 'Trophy Vault',
        new_zero:     'New Team (0 XP)',
        podium:       'Champions Podium',
        championships:'Strongest Team & Cups',
        public_profile:'Public Team Profile',
      },
      L: {
        playerName: 'Kareem Khaled',
        playerPos:  'Position: CM',
        teamImmortal:'Ahly Aswan Immortal',
        teamZero:    'Rising Falcon FC',
        teamOther:   'Nuba Stars',
        immortalAr:  'Immortal',
        legendaryAr: 'Legendary',
        noShieldAr:  'Unranked',
        season1:     'Season 1 • 2027 Pre-Launch',
        seasonXp:    'Season XP',
        cumXp:       'Lifetime',
        championships:'Titles',
        wins:        'Wins',
        winPct:      'Win %',
        streak:      'Streak',
        members:     'Squad',
        rankPts:     'Rank Pts',
        shareCard:   'Share Team Card',
        editProfile: 'Edit Player Profile',
        editProfileSub:'Update name, phone number, position and avatar',
        openMyTeam:  'Manage My Team & Missions',
        openMyTeamSub:'Inspect shield tier, vault badges and monthly targets',
        maxRankReached:'Highest Season Tier Reached',
        weightedCond:'Immortal Req (Weighted)',
        recordText:  '11W • 1D • 1L',
        vspSpecialGift:'VSP Immortal Exclusive Reward',
        giftStatus:  'Preparing',
        giftBody:    'Your squad qualified in Immortal Tier for an official VSP Team Kit. Select player sizes.',
        playerSize:  'Kareem Khaled • Size L',
        freeHourTitle:'Monthly Champion Free Hours',
        freeHourMeta:'Redeemable at any Aswan pitch with zero expiry',
        bookNow:     'Book Pitch',
        missionsNav: 'Monthly Missions',
        missionsSub: 'Competitive Monthly Targets',
        missionsPoolNote:'600+ XP Available',
        m1Title:'Completed Challenges',  m1Prog:'Progress: 6 of 8',
        m2Title:'Official Match Wins',   m2Prog:'Progress: 4 of 5',
        m3Title:'Face Distinct Rivals',  m3Prog:'Progress: 5 of 6',
        m4Title:'Championship Entry',    m4Prog:'All stages completed',
        done:'Done',
        achievementsNav:'Trophy Vault',
        achSummaryText: '4 of 5 Verified Badges Unlocked',
        achFeaturedTag: 'Featured Unlocked Trophy',
        achUnlocked:    'Unlocked',
        achLocked:      'Locked',
        zeroTip:        'Play your first matches to unlock Silver Shield',
        zeroSub:        '1,500 XP remaining to unlock first competitive shield',
        zeroUnranked:   'Unranked this month yet',
        tabStrongest:'Strongest Team', tabTeams:'Teams', tabCups:'Championships',
        allSports:'All Sports', aswanCity:'Aswan',
        seasonRules:'Bi-Monthly Season • Win 3 pts • Draw 1 • Loss 0',
        zCash:'1–5: 1,500 EGP Pool',
        zFree:'6–10: Free Hour',
        zComp:'11+: Competition',
        ptsUnit:'pts', egp:'EGP',
        strongestTitle:'Strongest Team Official Championship',
        strongestSub:'4 Teams • 5 Players + GK • 5 Field Skill Trials',
        stTeamsHead:'Participating Teams & Standings',
        cup1:'Golden Nile Cup — Aswan',
        cup2:'Aswan & Kom Ombo Champions League',
        liveBadge:'Live', nov17:'17 Nov',
        teamsLeft16:'16 Squad Slots Remaining',
        prize:'Prize', fee:'Entry', start:'Kickoff', joinNow:'Join Championship',
        scheduleTitle:'Live Match Schedule',
        scheduleNote:'Bracket generates once 16 squads lock in',
        publicLocation:'Aswan • Football',
        publicBioTitle:'Club Bio',
        publicBioBody:'Competitive 6v6 & 5v5 football squad representing Aswan Governorate.',
        captain:'Waleed Ismail • Head Captain',
        tapInspect:'Tap any 3D shield or badge to open inspection preview',
        monthlyStanding:'Monthly Standing (2026-11)',
      },
    },
  };

  const TIERS = [
    { id:'silver',    xp:'1,500',   img:'./assets/shield_silver.png',    ar:'الفضي',    en:'Silver'    },
    { id:'gold',      xp:'3,000',   img:'./assets/shield_gold.png',      ar:'الذهبي',   en:'Gold'      },
    { id:'diamond',   xp:'5,000',   img:'./assets/shield_diamond.png',   ar:'الماسي',   en:'Diamond'   },
    { id:'elite',     xp:'8,000',   img:'./assets/shield_elite.png',     ar:'النخبة',   en:'Elite'     },
    { id:'legendary', xp:'12,000',  img:'./assets/shield_legendary.png', ar:'الأسطوري', en:'Legendary' },
    { id:'immortal',  xp:'15,000+', img:'./assets/shield_immortal.png',  ar:'الخالد',   en:'Immortal'  },
  ];

  const BASELINE_MAP = {
    hero:          './baseline/after_android_team_card_hero_ar.png',
    my_team:       './baseline/after_android_my_team_immortal_ar.png',
    missions:      './baseline/after_android_my_team_missions_ar.png',
    achievements:  './baseline/after_android_my_team_rewards_achievements_ar.png',
    new_zero:      './baseline/after_android_my_team_new_zero_ar.png',
    podium:        './baseline/after_android_champions_podium_ar.png',
    championships: './baseline/after_android_strongest_team_ar.png',
    public_profile:'./baseline/after_android_team_profile_public_ar.png',
  };

  const REFERENCE_MAP = {
    hero:          { img:'./references/ref_efootball_official.png', titleAr:'مرجع eFootball™ (البطاقات الداكنة والدرع العائم)', titleEn:'eFootball™ Official Reference (Dark Arena Hero & Metallic Crest)' },
    my_team:       { img:'./references/ref_lol_ranked_wiki.png',    titleAr:'مرجع League of Legends Ranked (تدرّج الدروع)', titleEn:'LoL Ranked Emblems Reference (Tier Silhouette Escalation)' },
    missions:      { img:'./references/ref_eafc25.png',             titleAr:'مرجع EA SPORTS FC™ 25 (البطاقات الرياضية والزوايا)', titleEn:'EA SPORTS FC™ 25 Reference (Sharp Sports Telemetry Cards)' },
    achievements:  { img:'./references/ref_lol_ranked_wiki.png',    titleAr:'مرجع League of Legends Ranked (الأوسمة والخزينة)', titleEn:'LoL Ranked Reference (Metallic Badge Materiality)' },
    new_zero:      { img:'./references/ref_efootball_official.png', titleAr:'مرجع eFootball™ (الوضوح والتسلسل البصري)', titleEn:'eFootball™ Reference (Clean Onboarding Contrast)' },
    podium:        { img:'./references/ref_efootball_official.png', titleAr:'مرجع eFootball™ (منصة التتويج وهوية الفرق)', titleEn:'eFootball™ Reference (Podium Rank & Club Identity)' },
    championships: { img:'./references/ref_eafc25.png',             titleAr:'مرجع EA SPORTS FC™ 25 (خلفيات البطولات الرياضية)', titleEn:'EA SPORTS FC™ 25 Reference (Stadium Campaign Backdrops)' },
    public_profile:{ img:'./references/ref_lol_ranked_wiki.png',    titleAr:'مرجع League of Legends Ranked (عرض الشعار)', titleEn:'LoL Ranked Reference (Floating Crest Stage)' },
  };

  function openModal(img, title, desc) {
    document.getElementById('modalMediaSlot').innerHTML = `<img src="${img}" alt="${title}" />`;
    document.getElementById('modalTitle').textContent = title;
    document.getElementById('modalDesc').textContent = desc;
    document.getElementById('inspectModal').classList.add('open');
  }

  function renderNav(active) {
    const n = I18N[state.lang].nav;
    return `<div class="phone-bottomnav">
      ${[['home',n.home],['matches',n.matches],['champions',n.champions],['bookings',n.bookings],['account',n.account]]
        .map(([id,lbl]) => `<div class="nav-item ${id===active?'active':''}"><div class="nav-dot">${SVG[id]}</div><span>${lbl}</span></div>`).join('')}
    </div>`;
  }

  function renderTierLadder(currentId='immortal', isZero=false) {
    return `<div class="tier-ladder">${TIERS.map(t => {
      const isCur = !isZero && t.id===currentId;
      const isDone= !isZero && TIERS.findIndex(x=>x.id===t.id) <= TIERS.findIndex(x=>x.id===currentId);
      return `<div class="ladder-node ${isDone?'done':''} ${isCur?'current':''}"
        data-inspect-img="${t.img}" data-inspect-title="${state.lang==='ar'?t.ar:t.en} (${t.xp} XP)"
        data-inspect-desc="${I18N[state.lang].L.tapInspect}">
        <img src="${t.img}" alt="${t.id}" /><span>${state.lang==='ar'?t.ar:t.en}</span>
      </div>`;
    }).join('')}</div>`;
  }

  function buildScreen(screenId) {
    const { L } = I18N[state.lang];
    let appBarTitle = '', activeBottom = 'account', body = '';

    // ========== 1. TEAM HERO CARD ==========
    if (screenId==='hero') {
      appBarTitle = I18N[state.lang].nav.account;
      body = `
        <div class="ap-panel" style="display:flex;align-items:center;justify-content:space-between;padding:10px 13px;">
          <div>
            <div style="font-size:14px;font-weight:800;">${L.playerName}</div>
            <div style="font-size:11px;font-weight:700;color:var(--vsp-green);">${L.playerPos}</div>
          </div>
          <div style="width:38px;height:38px;border-radius:50%;border:2px solid rgba(255,224,130,0.5);display:grid;place-items:center;font-weight:900;color:var(--tier-immortal);">K</div>
        </div>

        <div class="ap-hero">
          <div class="ap-floating-shield"
            data-inspect-img="./assets/shield_immortal.png"
            data-inspect-title="${L.immortalAr}"
            data-inspect-desc="15,850 XP • 64/60 ${state.lang==='ar'?'تحدياً موزوناً':'Weighted Challenges'}">
            <img src="./assets/shield_immortal.png" alt="Immortal Shield" />
          </div>
          <div class="ap-hero-inner">
            <div class="ap-hero-bg" style="background-image:url('./assets/campaign_arena_hero.jpg');"></div>
            <div class="ap-hero-scrim"></div>
            <div class="ap-hero-content">
              <div class="ap-hero-top">
                <span class="ap-season-code">VSP // S01</span>
                <span class="egp-badge num-en"><span class="bidi-ltr">#4</span> • ${L.championships}: <span class="bidi-ltr">2</span></span>
              </div>
              <div class="ap-hero-center">
                <div class="ap-team-name">${L.teamImmortal}</div>
                <div class="ap-tier-headline">
                  <span class="ap-tier-label">${L.immortalAr}</span>
                </div>
                <div class="ap-xp-row"><span class="ap-xp-big">15,850</span><span class="ap-xp-unit">XP</span></div>
              </div>
              <div class="ap-telemetry">
                <div class="ap-tel-cell"><div class="ap-tel-val bidi-ltr">85%</div><div class="ap-tel-lbl">${L.winPct}</div></div>
                <div class="ap-tel-cell"><div class="ap-tel-val bidi-ltr">11</div><div class="ap-tel-lbl">${L.wins}</div></div>
                <div class="ap-tel-cell"><div class="ap-tel-val bidi-ltr" style="color:var(--tier-immortal);">4</div><div class="ap-tel-lbl">${L.streak}</div></div>
                <div class="ap-tel-cell"><div class="ap-tel-val bidi-ltr">2</div><div class="ap-tel-lbl">${L.championships}</div></div>
              </div>
              ${renderTierLadder('immortal')}
            </div>
          </div>
        </div>

        <button class="vsp-cta chamfer">${L.shareCard}</button>

        <div style="font-size:12px;font-weight:800;color:var(--text-mid);margin-top:2px;">${state.lang==='ar'?'الحساب السريع':'Quick Account'}</div>
        <div class="quick-link-row">
          <div><div style="font-size:12.5px;font-weight:800;">${L.editProfile}</div><div style="font-size:10.5px;color:var(--text-mid);">${L.editProfileSub}</div></div>
          <span class="meta-chip">›</span>
        </div>
        <div class="quick-link-row">
          <div><div style="font-size:12.5px;font-weight:800;">${L.openMyTeam}</div><div style="font-size:10.5px;color:var(--text-mid);">${L.openMyTeamSub}</div></div>
          <span class="meta-chip">›</span>
        </div>
      `;
    }

    // ========== 2. MY TEAM IMMORTAL ==========
    else if (screenId==='my_team') {
      appBarTitle = L.teamImmortal;
      body = `
        <div class="team-pills-bar">
          <div class="team-switch-pill active">${L.teamImmortal} ✓</div>
          <div class="team-switch-pill">${L.teamZero}</div>
        </div>

        <div class="ap-hero">
          <div class="ap-floating-shield" data-inspect-img="./assets/shield_immortal.png" data-inspect-title="${L.immortalAr}" data-inspect-desc="15,850 XP • 64/60">
            <img src="./assets/shield_immortal.png" alt="Immortal" />
          </div>
          <div class="ap-hero-inner">
            <div class="ap-hero-bg" style="background-image:url('./assets/campaign_arena_hero.jpg');"></div>
            <div class="ap-hero-scrim"></div>
            <div class="ap-hero-content">
              <div class="ap-hero-top">
                <span class="ap-season-code">${L.season1}</span>
                <span class="egp-badge num-en"><span class="bidi-ltr">#4</span> • <span class="bidi-ltr">34 ${L.ptsUnit}</span></span>
              </div>
              <div class="ap-hero-center">
                <div class="ap-tier-headline"><span class="ap-tier-label">${L.immortalAr}</span></div>
                <div class="ap-xp-row"><span class="ap-xp-big">15,850</span><span class="ap-xp-unit">XP</span></div>
                <div style="font-size:11px;color:var(--text-mid);margin-top:3px;">${L.cumXp}: <span class="bidi-ltr num-en">28,400 XP</span></div>
              </div>
              <div class="ap-prog-panel">
                <div class="ap-prog-row"><span>${L.maxRankReached}</span><span class="num-en bidi-ltr" style="color:var(--tier-immortal);">15,850 XP</span></div>
                <div class="ap-track"><div class="ap-fill" style="width:100%;"></div></div>
                <div class="ap-prog-row" style="margin-top:7px;"><span>${L.weightedCond}</span><span class="num-en bidi-ltr" style="color:#38BDF8;">64 / 60</span></div>
                <div class="ap-track"><div class="ap-fill diamond" style="width:100%;"></div></div>
              </div>
            </div>
          </div>
        </div>

        <div class="ap-panel" style="border-color:rgba(255,224,130,0.30);">
          <div style="display:flex;align-items:center;gap:10px;margin-bottom:8px;">
            <img src="./assets/podium_crown_1st.png" style="width:36px;height:36px;object-fit:contain;" />
            <div>
              <div style="font-size:13px;font-weight:800;">${L.vspSpecialGift}</div>
              <div style="font-size:10.5px;color:var(--tier-immortal);">${L.giftStatus}</div>
            </div>
          </div>
          <p style="font-size:11.5px;color:var(--text-mid);line-height:1.45;margin-bottom:8px;">${L.giftBody}</p>
          <div style="background:rgba(0,0,0,0.35);border-radius:8px;padding:8px 10px;font-size:11.5px;display:flex;justify-content:space-between;">
            <span>${L.playerSize}</span><span>▾</span>
          </div>
        </div>

        <div class="ap-panel" style="display:flex;align-items:center;justify-content:space-between;gap:10px;">
          <div style="min-width:0;">
            <div style="font-size:12.5px;font-weight:800;">${L.freeHourTitle}</div>
            <div style="font-size:10.5px;color:var(--text-mid);margin-top:2px;">${L.freeHourMeta}</div>
          </div>
          <button class="vsp-cta compact">${L.bookNow}</button>
        </div>
      `;
    }

    // ========== 3. MONTHLY MISSIONS (No duplicate title, no outer double-box) ==========
    else if (screenId==='missions') {
      appBarTitle = L.missionsNav;
      const missions = [
        { title:L.m1Title, prog:L.m1Prog, xp:'+250 XP', cls:'cyan',   done:6, total:8, img:'./assets/badge_champion.png' },
        { title:L.m2Title, prog:L.m2Prog, xp:'+200 XP', cls:'amber',  done:4, total:5, img:'./assets/badge_streak.png' },
        { title:L.m3Title, prog:L.m3Prog, xp:'+150 XP', cls:'purple', done:5, total:6, img:'./assets/badge_rival.png' },
        { title:L.m4Title, prog:L.m4Prog, xp:L.done,    cls:'done',   done:1, total:1, img:'./assets/trophy_championship.png' },
      ];
      body = `
        <div class="missions-header-strip">
          <div>
            <div style="font-size:12.5px;font-weight:800;">${L.missionsSub}</div>
            <div style="font-size:10.5px;color:var(--tier-immortal);margin-top:2px;"><span class="bidi-ltr num-en">${L.missionsPoolNote}</span></div>
          </div>
          <span class="egp-badge num-en bidi-ltr">2026-11</span>
        </div>
        <div style="display:flex;flex-direction:column;gap:9px;">
          ${missions.map(m => `
            <div class="mission-item ${m.cls}">
              <div class="mission-top">
                <div class="mission-meta">
                  <img class="mission-icon-img" src="${m.img}" alt="" />
                  <div style="min-width:0;">
                    <div style="font-size:12.5px;font-weight:800;">${m.title}</div>
                    <div style="font-size:10.5px;color:var(--text-mid);">${m.prog}</div>
                  </div>
                </div>
                <span class="xp-pill ${m.cls} bidi-ltr num-en">${m.xp}</span>
              </div>
              ${m.total>1
                ? `<div class="seg-bar steps-${m.total}">${Array.from({length:m.total},(_,i)=>`<div class="seg-cell ${i<m.done?'on '+m.cls:''}"></div>`).join('')}</div>`
                : `<div class="seg-bar steps-5" style="grid-template-columns:1fr;"><div class="seg-cell on gold"></div></div>`}
            </div>`).join('')}
        </div>
      `;
    }

    // ========== 4. ACHIEVEMENTS VAULT (No duplicate title, no outer double-box) ==========
    else if (screenId==='achievements') {
      appBarTitle = L.achievementsNav;
      const cards = [
        { img:'./assets/badge_champion.png', title:state.lang==='ar'?'بطل البطولات':'Cup Champion',       desc:state.lang==='ar'?'التتويج بلقب بطولة رسمية معتمدة':'Win an official VSP championship',     on:true },
        { img:'./assets/shield_immortal.png',title:state.lang==='ar'?'درع الخالدين':'Immortal Tier',     desc:state.lang==='ar'?'15,000 XP و60 تحدياً موزوناً':'15,000 XP + 60 Weighted Challenges',   on:true },
        { img:'./assets/badge_streak.png',   title:state.lang==='ar'?'سلسلة 3 انتصارات':'3-Win Streak',  desc:state.lang==='ar'?'الفوز في 3 مباريات متتالية':'3 consecutive official wins',                on:true },
        { img:'./assets/badge_rival.png',    title:state.lang==='ar'?'مواجهة 5 فرق':'5 Distinct Rivals', desc:state.lang==='ar'?'خوض مباريات ضد 5 فرق مختلفة':'Face 5 unique rival squads',              on:true },
        { img:'./assets/badge_locked.png',   title:state.lang==='ar'?'سلسلة 10 انتصارات':'10-Win Streak',desc:state.lang==='ar'?'10 انتصارات متتالية بدون هزيمة':'10 unbeaten wins in a row',            on:false},
      ];
      const feat = cards[0];
      const rest = cards.slice(1);
      body = `
        <div class="ach-summary-bar">
          <span style="font-size:12px;font-weight:800;color:var(--text-mid);">${L.achSummaryText}</span>
          <span class="egp-badge num-en bidi-ltr">4 / 5</span>
        </div>
        <div class="b-spotlight-trophy" data-inspect-img="${feat.img}" data-inspect-title="${feat.title}" data-inspect-desc="${feat.desc}">
          <img src="${feat.img}" alt="${feat.title}" />
          <div style="min-width:0;">
            <span class="b-regalia-chip" style="font-size:9.5px;padding:2px 8px;">${L.achFeaturedTag}</span>
            <div style="font-size:15px;font-weight:900;margin-top:5px;">${feat.title}</div>
            <div style="font-size:11px;color:var(--text-mid);margin-top:2px;">${feat.desc}</div>
          </div>
        </div>
        <div class="trophy-grid">
          ${rest.map(c=>`
            <div class="trophy-card ${c.on?'unlocked':'locked'}" data-inspect-img="${c.img}" data-inspect-title="${c.title}" data-inspect-desc="${c.desc}">
              <span class="trophy-status ${c.on?'on':'off'}">${c.on?L.achUnlocked:L.achLocked}</span>
              <img src="${c.img}" alt="${c.title}" />
              <div class="trophy-title">${c.title}</div>
              <div class="trophy-desc">${c.desc}</div>
            </div>`).join('')}
        </div>
      `;
    }

    // ========== 5. NEW TEAM 0 XP ==========
    else if (screenId==='new_zero') {
      appBarTitle = I18N[state.lang].screens.my_team;
      const targetLine = state.lang==='ar' ? 'بدون درع ➔ الفضي' : 'Unranked ➔ Silver';
      body = `
        <div class="team-pills-bar">
          <div class="team-switch-pill active">${L.teamZero} ✓</div>
          <div class="team-switch-pill">${L.teamImmortal}</div>
        </div>

        <div class="ap-hero">
          <div class="ap-floating-shield empty" data-inspect-img="./assets/badge_locked.png" data-inspect-title="${L.noShieldAr}" data-inspect-desc="${L.zeroSub}">
            <img src="./assets/badge_locked.png" alt="Locked" />
          </div>
          <div class="ap-hero-inner tier-empty">
            <div class="ap-hero-bg" style="background-image:url('./assets/campaign_arena_hero.jpg');opacity:0.16;"></div>
            <div class="ap-hero-scrim"></div>
            <div class="ap-hero-content">
              <div class="ap-hero-top">
                <span class="ap-season-code" style="color:var(--tier-silver);border-color:var(--tier-silver);background:rgba(203,213,225,0.12);">${L.season1}</span>
                <span class="meta-chip bidi-ltr num-en">0 XP</span>
              </div>
              <div class="ap-hero-center">
                <div class="ap-team-name">${L.teamZero}</div>
                <div class="ap-tier-headline"><span class="ap-tier-label" style="color:var(--tier-silver);">${L.noShieldAr}</span></div>
                <div style="font-size:11px;color:var(--text-mid);margin-top:5px;">${L.zeroTip}</div>
              </div>
              <div class="ap-prog-panel">
                <div class="ap-prog-row"><span>${targetLine}</span><span class="num-en bidi-ltr">0 / 1,500 XP</span></div>
                <div class="ap-track"><div class="ap-fill" style="width:4%;background:var(--tier-silver);"></div></div>
              </div>
              ${renderTierLadder('silver', true)}
            </div>
          </div>
        </div>

        <div class="ap-panel" style="display:flex;align-items:center;justify-content:space-between;gap:10px;">
          <div style="min-width:0;">
            <div style="font-size:12px;font-weight:800;">${L.monthlyStanding}</div>
            <div style="font-size:11px;color:var(--text-mid);">${L.zeroUnranked}</div>
          </div>
          <button class="vsp-cta compact">${L.joinNow}</button>
        </div>
      `;
    }

    // ========== 6. CHAMPIONS PODIUM — V3.2 (Medallions + Top-3 Team Logos) ==========
    else if (screenId==='podium') {
      appBarTitle = I18N[state.lang].nav.champions;
      activeBottom = 'champions';
      const nile1  = state.lang==='ar' ? 'نيل النيل'   : 'Nile FC';
      const nasr2  = state.lang==='ar' ? 'نجوم النصر'  : 'Nasr Stars';
      const majd3  = state.lang==='ar' ? 'نيل المجد'   : 'Nile Glory';
      const kombo5 = state.lang==='ar' ? 'نيل كوم أمبو': 'Kom Ombo Nile';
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

        <div style="font-size:10px;color:var(--text-mid);text-align:center;">${L.seasonRules}</div>

        <div class="zone-legend">
          <div class="zone-chip cash">${L.zCash}</div>
          <div class="zone-chip free">${L.zFree}</div>
          <div class="zone-chip comp">${L.zComp}</div>
        </div>

        <!-- V3.2 PODIUM: Circular Medallions + Team Club Emblems -->
        <div class="ap-podium-stage">
          <div class="ap-podium-top">

            <!-- #2 Silver + Nasr Stars Crest -->
            <div class="ap-podium-slot">
              <div class="ap-podium-disc-wrap r2">
                <div class="ap-podium-disc rank-2"
                  data-inspect-img="./assets/podium_silver_2nd.png"
                  data-inspect-title="#2 ${nasr2}"
                  data-inspect-desc="37 ${L.ptsUnit}">
                  <img src="./assets/podium_silver_2nd.png" alt="#2 Silver" />
                </div>
                <div class="ap-podium-team-crest">${TEAM_LOGOS.nasr}</div>
              </div>
              <div class="ap-podium-info">
                <div class="ap-podium-rank r2 bidi-ltr">#2</div>
                <div class="ap-podium-name">${nasr2}</div>
                <div class="ap-podium-pts"><span class="bidi-ltr num-en">37 ${L.ptsUnit}</span></div>
              </div>
            </div>

            <!-- #1 Gold + Nile FC Crest -->
            <div class="ap-podium-slot">
              <div class="ap-podium-disc-wrap r1">
                <div class="ap-podium-disc rank-1"
                  data-inspect-img="./assets/podium_crown_1st.png"
                  data-inspect-title="#1 ${nile1}"
                  data-inspect-desc="41 ${L.ptsUnit} • 500 ${L.egp}">
                  <img src="./assets/podium_crown_1st.png" alt="#1 Crown" />
                </div>
                <div class="ap-podium-team-crest">${TEAM_LOGOS.nile}</div>
              </div>
              <div class="ap-podium-info">
                <div class="ap-podium-rank r1 bidi-ltr">#1</div>
                <div class="ap-podium-name">${nile1}</div>
                <div class="ap-podium-pts r1"><span class="bidi-ltr num-en">41 ${L.ptsUnit} • 500 ${L.egp}</span></div>
              </div>
            </div>

            <!-- #3 Bronze + Nile Glory Crest -->
            <div class="ap-podium-slot">
              <div class="ap-podium-disc-wrap r3">
                <div class="ap-podium-disc rank-3"
                  data-inspect-img="./assets/podium_bronze_3rd.png"
                  data-inspect-title="#3 ${majd3}"
                  data-inspect-desc="36 ${L.ptsUnit}">
                  <img src="./assets/podium_bronze_3rd.png" alt="#3 Bronze" />
                </div>
                <div class="ap-podium-team-crest">${TEAM_LOGOS.majd}</div>
              </div>
              <div class="ap-podium-info">
                <div class="ap-podium-rank r3 bidi-ltr">#3</div>
                <div class="ap-podium-name">${majd3}</div>
                <div class="ap-podium-pts"><span class="bidi-ltr num-en">36 ${L.ptsUnit}</span></div>
              </div>
            </div>

          </div>
        </div>

        <!-- Dir C editorial rows for #4+ -->
        <div class="rank-row mine">
          <div class="rank-row-left">
            <strong class="rank-num bidi-ltr" style="color:var(--tier-immortal);">#4</strong>
            <img class="shield-mini" src="./assets/shield_immortal.png" />
            <div style="min-width:0;">
              <div style="font-size:12px;font-weight:800;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${L.teamImmortal}</div>
              <div style="font-size:10px;color:var(--text-mid);">${L.recordText} • ${L.aswanCity}</div>
            </div>
          </div>
          <div style="display:flex;align-items:center;gap:5px;flex-shrink:0;">
            <span class="egp-badge bidi-ltr num-en">220 ${L.egp}</span>
            <span class="num-en bidi-ltr" style="font-size:10.5px;font-weight:800;color:var(--text-mid);">34 ${L.ptsUnit}</span>
          </div>
        </div>

        <div class="rank-row">
          <div class="rank-row-left">
            <strong class="rank-num bidi-ltr">#5</strong>
            <img class="shield-mini" src="./assets/shield_legendary.png" />
            <div style="min-width:0;">
              <div style="font-size:12px;font-weight:800;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${kombo5}</div>
              <div style="font-size:10px;color:var(--text-mid);">${state.lang==='ar'?'11 ف • 1 ت • 2 خ':'11W • 1D • 2L'}</div>
            </div>
          </div>
          <div style="display:flex;align-items:center;gap:5px;flex-shrink:0;">
            <span class="egp-badge bidi-ltr num-en">180 ${L.egp}</span>
            <span class="num-en bidi-ltr" style="font-size:10.5px;font-weight:800;color:var(--text-mid);">32 ${L.ptsUnit}</span>
          </div>
        </div>
      `;
    }

    // ========== 7. CHAMPIONSHIPS & STRONGEST TEAM (Original Sports Backdrops + 4 Teams) ==========
    else if (screenId==='championships') {
      appBarTitle = I18N[state.lang].nav.champions;
      activeBottom = 'champions';
      const stTeams = [
        { name: state.lang==='ar'?'نجوم النصر':'Nasr Stars',  logo: TEAM_LOGOS.nasr,  pts: state.lang==='ar'?'0.0 نقطة':'0.0 pts' },
        { name: state.lang==='ar'?'نيل المجد':'Nile Glory',   logo: TEAM_LOGOS.majd,  pts: state.lang==='ar'?'0.0 نقطة':'0.0 pts' },
        { name: state.lang==='ar'?'عاصفة أسوان':'Aswan Storm', logo: TEAM_LOGOS.aswan, pts: state.lang==='ar'?'0.0 نقطة':'0.0 pts' },
        { name: state.lang==='ar'?'أسود كيما':'Kima Lions',   logo: TEAM_LOGOS.kima,  pts: state.lang==='ar'?'0.0 نقطة':'0.0 pts' },
      ];
      body = `
        <div class="champ-subtabs">
          <div class="champ-tab active">${L.tabStrongest}</div>
          <div class="champ-tab">${L.tabTeams}</div>
          <div class="champ-tab">${L.tabCups}</div>
        </div>

        <!-- Strongest Team — Original Stadium Floodlights Sports Backdrop -->
        <div class="ap-champ-card">
          <div class="ap-champ-bg" style="background-image:url('./assets/strongest_team_bg.jpg');"></div>
          <div class="ap-champ-scrim"></div>
          <img src="./assets/trophy_strongest_team.png" alt="Strongest Team"
            data-inspect-img="./assets/trophy_strongest_team.png"
            data-inspect-title="${L.strongestTitle}" data-inspect-desc="${L.strongestSub}" />
          <div style="min-width:0;">
            <div style="font-size:13px;font-weight:900;">${L.strongestTitle}</div>
            <div style="font-size:10px;color:var(--text-mid);margin:3px 0 6px;">${L.strongestSub}</div>
            <div class="st-prizes">
              <div class="st-prize-cell r1">
                <div class="st-rank-label bidi-ltr" style="color:var(--tier-immortal);">${state.lang==='ar'?'#1':'1st'}</div>
                <div class="st-xp-val bidi-ltr num-en" style="color:var(--tier-immortal);">1,400 XP</div>
              </div>
              <div class="st-prize-cell r2">
                <div class="st-rank-label bidi-ltr" style="color:var(--tier-silver);">${state.lang==='ar'?'#2':'2nd'}</div>
                <div class="st-xp-val bidi-ltr num-en" style="color:var(--tier-silver);">1,100 XP</div>
              </div>
              <div class="st-prize-cell r3">
                <div class="st-rank-label bidi-ltr" style="color:var(--tier-legendary);">${state.lang==='ar'?'#3':'3rd'}</div>
                <div class="st-xp-val bidi-ltr num-en" style="color:var(--tier-legendary);">800 XP</div>
              </div>
              <div class="st-prize-cell">
                <div class="st-rank-label bidi-ltr" style="color:var(--text-mid);">${state.lang==='ar'?'#4':'4th'}</div>
                <div class="st-xp-val bidi-ltr num-en" style="color:var(--text-mid);">600 XP</div>
              </div>
            </div>
          </div>
        </div>

        <!-- Strongest Team 4 Squads Standings (matches real V2 data) -->
        <div class="ap-panel" style="padding:10px 12px;">
          <div style="font-size:11.5px;font-weight:800;color:var(--text-mid);margin-bottom:7px;">${L.stTeamsHead}</div>
          <div style="display:flex;flex-direction:column;gap:6px;">
            ${stTeams.map(t => `
              <div style="display:flex;align-items:center;justify-content:space-between;padding:6px 8px;background:rgba(255,255,255,0.03);border-radius:8px;">
                <div style="display:flex;align-items:center;gap:8px;">
                  <div style="width:24px;height:24px;border-radius:50%;overflow:hidden;flex-shrink:0;">${t.logo}</div>
                  <span style="font-size:11.5px;font-weight:700;">${t.name}</span>
                </div>
                <span class="num-en bidi-ltr" style="font-size:10.5px;font-weight:700;color:var(--text-mid);">${t.pts}</span>
              </div>`).join('')}
          </div>
        </div>

        <!-- Golden Nile Cup — Original Championship Pitch Backdrop -->
        <div class="ap-champ-card" style="border-color:rgba(159,223,2,0.34);">
          <div class="ap-champ-bg" style="background-image:url('./assets/championship_bg.jpg');"></div>
          <div class="ap-champ-scrim"></div>
          <img src="./assets/trophy_championship.png" alt="Championship Cup"
            data-inspect-img="./assets/trophy_championship.png"
            data-inspect-title="${L.cup1}" data-inspect-desc="5,000 ${L.egp} • 500 ${L.egp}" />
          <div style="min-width:0;">
            <div style="display:flex;justify-content:space-between;align-items:center;gap:6px;">
              <strong style="font-size:12.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${L.cup1}</strong>
              <span class="egp-badge" style="color:var(--vsp-green);border-color:rgba(159,223,2,0.4);">${L.liveBadge}</span>
            </div>
            <div class="champ-metrics-3">
              <div class="champ-metric-box"><small>${L.prize}</small><strong class="num-en bidi-ltr">5,000 ${L.egp}</strong></div>
              <div class="champ-metric-box"><small>${L.fee}</small><strong class="num-en bidi-ltr">500 ${L.egp}</strong></div>
              <div class="champ-metric-box"><small>${L.start}</small><strong>${L.nov17}</strong></div>
            </div>
          </div>
        </div>

        <div class="ap-sport-card" style="position:relative;overflow:hidden;">
          <div class="ap-champ-bg" style="background-image:url('./assets/campaign_arena_hero.jpg');opacity:0.20;"></div>
          <div class="ap-champ-scrim"></div>
          <div style="position:relative;z-index:2;">
            <div style="margin-bottom:9px;">
              <div style="font-size:13px;font-weight:900;">${L.cup2}</div>
              <div style="font-size:11px;color:var(--text-mid);margin-top:2px;">${L.aswanCity} • ${L.teamsLeft16}</div>
            </div>
            <button class="vsp-cta chamfer">${L.joinNow}</button>
          </div>
        </div>

        <div class="ap-panel">
          <div style="font-size:12px;font-weight:800;margin-bottom:3px;">${L.scheduleTitle}</div>
          <div style="font-size:10.5px;color:var(--text-mid);">${L.scheduleNote}</div>
        </div>
      `;
    }

    // ========== 8. PUBLIC TEAM PROFILE ==========
    else if (screenId==='public_profile') {
      appBarTitle = state.lang==='ar' ? 'ملف الفريق' : 'Team Profile';
      activeBottom = 'champions';
      body = `
        <div style="margin-top:34px;">
          <div class="b-crest-stage">
            <div class="b-floating-crest" data-inspect-img="./assets/shield_legendary.png" data-inspect-title="${L.legendaryAr}" data-inspect-desc="12,400 XP • 7th Rank">
              <img src="./assets/shield_legendary.png" alt="Legendary" />
            </div>
            <span class="b-regalia-chip">${L.legendaryAr} • <span class="bidi-ltr num-en">#7</span> • ${L.publicLocation}</span>
            <h2 class="b-team-title">${L.teamOther}</h2>
            <div class="b-metric-orbs">
              <div class="b-orb-tile"><div class="b-orb-val bidi-ltr" style="color:var(--tier-gold);">79</div><div class="b-orb-lbl">${L.rankPts}</div></div>
              <div class="b-orb-tile"><div class="b-orb-val bidi-ltr" style="color:#38BDF8;">26</div><div class="b-orb-lbl">${L.wins}</div></div>
              <div class="b-orb-tile"><div class="b-orb-val bidi-ltr">3</div><div class="b-orb-lbl">${L.championships}</div></div>
            </div>
          </div>
        </div>

        <div class="ap-panel">
          <div style="font-size:12.5px;font-weight:800;margin-bottom:4px;">${L.publicBioTitle}</div>
          <p style="font-size:11.5px;color:var(--text-mid);">${L.publicBioBody}</p>
        </div>

        <div class="ap-panel" style="display:flex;justify-content:space-between;align-items:center;">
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

  function render() {
    const t = I18N[state.lang];
    document.documentElement.lang = state.lang;
    document.documentElement.dir  = state.lang==='ar' ? 'rtl' : 'ltr';
    document.body.className = `lang-${state.lang} viewport-${state.vp}`;

    document.getElementById('studioTitle').textContent = t.studioTitle;
    document.getElementById('studioSub').textContent   = t.studioSub;
    document.getElementById('modalCloseBtn').textContent = t.modalClose;

    document.querySelectorAll('#langGroup .ctrl-btn').forEach(b=>b.classList.toggle('active',b.dataset.lang===state.lang));
    document.querySelectorAll('#vpGroup .ctrl-btn').forEach(b=>b.classList.toggle('active',b.dataset.vp===state.vp));
    document.querySelectorAll('#compareGroup .ctrl-btn').forEach(b=>b.classList.toggle('active',b.dataset.compare===state.compare));

    const nav = document.getElementById('screenNav');
    nav.innerHTML = Object.entries(t.screens)
      .map(([id,lbl])=>`<button class="scr-tab ${state.screen===id?'active':''}" data-screen="${id}">${lbl}</button>`)
      .join('');

    const stage = document.getElementById('studioStage');
    const v32Col = `
      <div class="stage-column">
        <div class="col-caption"><span class="col-badge v32">V3.2 ARENA PRESTIGE</span><span>${state.lang==='ar'?'الصقل البصري النهائي':'Final Visual Polish'}</span></div>
        ${buildScreen(state.screen)}
      </div>`;

    const baseSrc = BASELINE_MAP[state.screen];
    const v2Col = baseSrc ? `
      <div class="stage-column">
        <div class="col-caption"><span class="col-badge v2">V2 BASELINE</span><span>${state.lang==='ar'?'التصميم السابق على Android':'Previous V2 Android'}</span></div>
        <div class="baseline-frame">
          <img src="${baseSrc}" alt="V2 Baseline" />
          <div class="baseline-note">${state.lang==='ar'?'لقطة حقيقية من التطبيق V2 قبل تعديلات V3':'Real V2 app screenshot before V3 redesign'}</div>
        </div>
      </div>` : '';

    const refMeta = REFERENCE_MAP[state.screen];
    const refCol = refMeta ? `
      <div class="stage-column">
        <div class="col-caption"><span class="col-badge ref">REFERENCE</span><span>${state.lang==='ar'?'المرجع البصري المعتمد':'Approved Visual Reference'}</span></div>
        <div class="reference-frame">
          <img src="${refMeta.img}" alt="Approved Visual Reference" />
          <div class="baseline-note">${state.lang==='ar'?refMeta.titleAr:refMeta.titleEn}</div>
        </div>
      </div>` : '';

    if (state.compare === 'ref') {
      stage.innerHTML = `<div class="stage-grid compare-2up">${v32Col}${refCol}</div>`;
    } else if (state.compare === 'v2') {
      stage.innerHTML = `<div class="stage-grid compare-2up">${v32Col}${v2Col}</div>`;
    } else if (state.compare === 'all') {
      stage.innerHTML = `<div class="stage-grid compare-3up">${v2Col}${v32Col}${refCol}</div>`;
    } else {
      stage.innerHTML = `<div class="stage-grid single-view">${v32Col}</div>`;
    }
  }

  document.addEventListener('click', e => {
    const dirBtn = e.target.closest('#langGroup .ctrl-btn');
    if (dirBtn) { state.lang = dirBtn.dataset.lang; render(); return; }
    const vpBtn = e.target.closest('#vpGroup .ctrl-btn');
    if (vpBtn) { state.vp = vpBtn.dataset.vp; render(); return; }
    const cmpBtn = e.target.closest('#compareGroup .ctrl-btn');
    if (cmpBtn) { state.compare = cmpBtn.dataset.compare; render(); return; }
    const scrBtn = e.target.closest('.scr-tab');
    if (scrBtn) { state.screen = scrBtn.dataset.screen; render(); return; }
    const inspEl = e.target.closest('[data-inspect-img]');
    if (inspEl) { openModal(inspEl.dataset.inspectImg, inspEl.dataset.inspectTitle, inspEl.dataset.inspectDesc); return; }
    if (e.target.id==='modalCloseBtn' || e.target.id==='inspectModal') {
      document.getElementById('inspectModal').classList.remove('open');
    }
  });

  render();
})();
