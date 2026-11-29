# VSP — تقرير مقارنة ما قبل وما بعد التنفيذ (Before / After Visual Regression Report)

**تاريخ التحقق:** 2026-11-28  
**البيئة المختبرة:** `vsp-staging` (`vtwgqyxglevcsxwdmhop`) — لم يتم المساس ببيئة الإنتاج `mktqkddbcddrxjxabdua` أو الدمج في `main`.

---

## 1. ملخص الحالة التنفيذية عبر المنصات الأربع

| السطح | عدد لقطات Before | عدد لقطات After (المُعاد التقاطها) | الحالة النهائية | أبرز الفروق المُتحقق منها بصريًا |
|---|---|---|---|---|
| **تطبيق أندرويد (لاعب + مالك)** | 48 ([`screenshots/android/`](screenshots/android/)) | 19 ([`screenshots/android_after/`](screenshots/android_after/)) | **VERIFIED** | دقة المبلغ العشري في التأكيد (`325.82 ج.م`)، غياب خيار الكاش والعربون (`دفع إلكتروني فوري 100%`)، استبدال `4.5 (0)` بشارة `ملعب جديد`، تقليص فراغ رأس شاشة الملعب، تعريب المحافظات (`مطروح` / `أسوان المدينة`)، رفع هدف لمس `كشف الحساب` وتبسيط كارت رصيد المالك (`285 ج.م`)، وإزالة التوهج الأخضر خارج الرئيسية |
| **الموقع العام (`vsp_website`)** | 13 ([`screenshots/web/`](screenshots/web/)) | 7 ([`screenshots/web_after/`](screenshots/web_after/)) | **VERIFIED** | تشغيل `/` بدون تعليق أو أخطاء `images.unsplash.com`، ظهور عنوان `<h1>` وأزرار الدعوة في الـ Hero، تشغيل `/teams` على Staging بدون خطأ الصلاحيات `42501` عبر دوال العرض العامة بدون بيانات شخصية، تعريب المحافظات في `/ranking` و`/teams`، وحذف `/pricing` و`emerald-*` |
| **لوحة الإدارة (`vsp-admin-panel`)** | 16 ([`screenshots/admin/`](screenshots/admin/)) | 7 ([`screenshots/admin_after/`](screenshots/admin_after/)) | **VERIFIED** | ظهور مؤشرات Staging الحقيقية بدل `0 ج.م` (`21,399.5 ج.م` إجمالي و`3,733.5 ج.م` تسويات معلقة)، حذف تبويب `باقات الاشتراك` و`كاش`/`العربون`، إزالة `[` من الأفاتار، إزالة الفاصلة العربية العالقة من الترحيب الإنجليزي (`Good Morning, Ahmed Admin QA (Admin)`)، واستبدال كل درجات `emerald-*` بـ `#9FDF02` و`#3B82F6` |

---

## 2. مقارنات بصرية موثقة (Before vs After)

### أ. تطبيق اللاعب والمالك (`VSP.App` — `Pixel_9` Staging)
1. **ملخص الدفع وتثبيت السعر (`Checkout`):**
   - **Before:** [`33_player_checkout_summary_ar.png`](screenshots/android/33_player_checkout_summary_ar.png) — اختلاف التقريب بين العداد (`325.8`) والتفصيل (`325.82`) وظهور إشارات مرتبطة بالعربون.
   - **After:** [`33_player_checkout_ar.png`](screenshots/android_after/33_player_checkout_ar.png) — تطابق تام (`325.82 ج.م` في البطاقة والزر النهائي + `300 ج.م` + `15.00 ج.م` عمولة + `10.82 ج.م` رسوم بنكية)، وبنص صريح: `هتختار وسيلة الدفع المناسبة داخل بوابة Paymob الرسمية.` دون أي خيار كاش أو عربون.
2. **شريط الحجز السفلي (`Booking Bottom Bar`):**
   - **Before:** [`32b_player_slot_selection_ar.png`](screenshots/android/32b_player_slot_selection_ar.png) / [`32_player_slot_selection_ar.png`](screenshots/android/32_player_slot_selection_ar.png) — ظهور `eg` في الإنجليزية وعدم وضوح التزامن الكامل.
   - **After:** [`32b_player_slot_selected_ar.png`](screenshots/android_after/32b_player_slot_selected_ar.png) — عرض موحّد `150 ج.م` + `+ 5% عمولة المنصة ورسوم الدفع الإلكتروني`، وتعديل `"egCurrency": "EGP"` في الترجمة الإنجليزية.
3. **تفاصيل الملعب (`Stadium Details`):**
   - **Before:** [`30_player_stadium_detail_ar.png`](screenshots/android/30_player_stadium_detail_ar.png) — مساحة فارغة طويلة في الأعلى وشارة `0.0` غير معبّرة للملاعب الجديدة.
   - **After:** [`30_player_stadium_details_ar.png`](screenshots/android_after/30_player_stadium_details_ar.png) — شريط صور بحد أقصى `280px`، وأزرار `48dp` بملصقات دلالية (`رجوع`، `مشاركة الملعب`، `إضافة للمفضلة`)، وشارة `ملعب جديد` عند `reviewsCount == 0`، و`دفع إلكتروني فوري 100%`.
4. **شاشات الترحيب، التسجيل، الدخول، الرئيسية، والأبطال (`Onboarding, Home, Champions`):**
   - **Before:** [`01_welcome_slide1.png`](screenshots/android/01_welcome_slide1.png), [`07_signup_player_ar.png`](screenshots/android/07_signup_player_ar.png), [`10_login_ar.png`](screenshots/android/10_login_ar.png), [`18_player_home_ar.png`](screenshots/android/18_player_home_ar.png), [`24_player_champions_teams_ar.png`](screenshots/android/24_player_champions_teams_ar.png).
   - **After:** [`01_welcome_slide1_ar.png`](screenshots/android_after/01_welcome_slide1_ar.png), [`07_signup_player_ar.png`](screenshots/android_after/07_signup_player_ar.png), [`09_vsp_date_picker.png`](screenshots/android_after/09_vsp_date_picker.png) (تعريب `مطروح` وتوسيع هدف GPS)، [`10_login_ar.png`](screenshots/android_after/10_login_ar.png) (بدون توهج أخضر خارج الرئيسية)، [`18_player_home_ar.png`](screenshots/android_after/18_player_home_ar.png) (شريط حالة `متاح` أزرق `#3B82F6` وتنظيم أفضل لبانر عدم التغطية)، [`24_player_champions_teams.png`](screenshots/android_after/24_player_champions_teams.png) (تعريب `أسوان` واستبدال `كاش` بـ `جوائز نقدية`/`جوائز مالية`).
5. **لوحة تحكم المالك وتحليلاته (`Owner Dashboard & Analytics`):**
   - **Before:** [`35_owner_dashboard_ar.png`](screenshots/android/35_owner_dashboard_ar.png), [`36_owner_analytics_ar.png`](screenshots/android/36_owner_analytics_ar.png).
   - **After:** [`35_owner_dashboard_ar.png`](screenshots/android_after/35_owner_dashboard_ar.png) (تسطيح صف الرصيد `جاهز للسحب الآن 285 ج.م` وهدف لمس `48dp` لرابط `كشف الحساب` وأفاتار نظيف `أ` دون `[` وبدون صفوف كاش/باقات)، [`36_owner_analytics_ar.png`](screenshots/android_after/36_owner_analytics_ar.png) (إظهار `دفع إلكتروني ورقمي (0%)` فقط وحفظ تنسيق الأرقام).

---

### ب. الموقع العام (`vsp_website`)
1. **الصفحة الرئيسية (سطح المكتب + الموبايل):**
   - **Before:** [`01_web_home_ar_desktop.png`](screenshots/web/01_web_home_ar_desktop.png), [`04_web_home_ar_mobile.png`](screenshots/web/04_web_home_ar_mobile.png) — تعليق التحميل وعدم وجود `<h1>` مرئي وأزرار CTA عند الفتح.
   - **After:** [`01_web_home_ar_desktop.png`](screenshots/web_after/01_web_home_ar_desktop.png), [`04_web_home_ar_mobile.png`](screenshots/web_after/04_web_home_ar_mobile.png) — عرض SSR كامل مع `<h1>` (`احجز ملعبك وادخل الماتش في ثوانٍ`)، عرض 26 ملعبًا معتمدًا بدون انهيار الصور أو تخطي أفقي (`overflow: false`).
2. **صفحة الفرق (`/teams`) والترتيب (`/ranking`):**
   - **Before:** [`06_web_teams_ar_desktop.png`](screenshots/web/06_web_teams_ar_desktop.png), [`07_web_ranking_ar_desktop.png`](screenshots/web/07_web_ranking_ar_desktop.png) — فشل `42501` في `/teams` وأسماء محافظات/دروع غير مترجمة في `/ranking`.
   - **After:** [`06_web_teams_ar_desktop.png`](screenshots/web_after/06_web_teams_ar_desktop.png), [`07_web_ranking_ar_desktop.png`](screenshots/web_after/07_web_ranking_ar_desktop.png) — عرض 50 فريقًا من دالة Staging الآمنة مع تعريب المحافظات والدروع وبدون `emerald-*`.

---

### ج. لوحة الإدارة (`vsp-admin-panel`)
1. **الرئيسية عربي وإنجليزي (`Dashboard AR / EN`):**
   - **Before:** [`03_admin_dashboard_ar.png`](screenshots/admin/03_admin_dashboard_ar.png), [`16_admin_dashboard_en.png`](screenshots/admin/16_admin_dashboard_en.png) — مؤشرات مالية صفرية بسبب خطأ مفاتيح `v_financial_reconciliation`، ووجود بند `باقات الاشتراك` و`العربون`، وبقاء عبارات عربية/فاصلة عربية في الوضع الإنجليزي.
   - **After:** [`03_admin_dashboard_ar.png`](screenshots/admin_after/03_admin_dashboard_ar.png), [`16_admin_dashboard_en.png`](screenshots/admin_after/16_admin_dashboard_en.png) — ظهور الأرقام الحقيقية (`21,399.5 ج.م` / `21,399.5 EGP`، `1,029` مستخدم، `41` ملعبًا، `115` حجزًا، `3,733.5` تسويات معلقة)، حذف `باقات الاشتراك`، إزالة الفاصلة العربية من الإنجليزية (`Good Morning, Ahmed Admin QA (Admin)`), وعرض صفحة الدخول الجديدة [`01_admin_login_ar_desktop.png`](screenshots/admin_after/01_admin_login_ar_desktop.png).
2. **الصفحات المالية والمراجعات وجوائز Immortal:**
   - **After:** [`04_admin_owner_audits_ar.png`](screenshots/admin_after/04_admin_owner_audits_ar.png), [`07_admin_payout_settlements_ar.png`](screenshots/admin_after/07_admin_payout_settlements_ar.png), [`10_admin_immortal_rewards_ar.png`](screenshots/admin_after/10_admin_immortal_rewards_ar.png), [`14_admin_payout_ledger_ar.png`](screenshots/admin_after/14_admin_payout_ledger_ar.png) — خلو كامل من `emerald-*`، وحذف `[` من الأحرف الأولى، وحذف الأقواس الفارغة و`جوائز الكاش`.

---

## 3. ما لم يُختبر حيًا (BLOCKED / خارج بيئة Windows)
- **Paymob Hosted Iframe & Live FCM Push (Staging):** `BLOCKED` حتى إدخال أسرار Staging (`PAYMOB_SECRET_KEY`, `PAYMOB_PUBLIC_KEY`, `PAYMOB_HMAC_SECRET`, `PAYMOB_INTEGRATION_ID_CARD`, `PAYMOB_INTEGRATION_ID_WALLET`, `FIREBASE_JSON`).
- **Golden Pixel Comparison on Windows vs Linux CI:** اختبارا Golden (`design_system_and_formatter_test.dart`) متأثران باختلاف محرك رسم الخطوط في Windows مقارنةً بمرجع Linux (`1.75%` و`2.28%` فرق بكسل)، ولن يتم حذفهما أو إضعاف الدقة لتمريرهما على Windows — التحقق الحقيقي يتم على Linux CI runner.
- **iOS Simulator:** غير متاح على نظام Windows.
