# دليل التسليم والتشغيل الآمن على Windows — SHADOW INK: REFORGED

> **الحالة عند التسليم:** الفرع **`reforged/v2-teravin-slice`** جاهز ومرفوع على المستودع الخاص **`https://github.com/zla318699-sys/SHADOW-INK-REFORGED.git`** (`isPrivate: true`).
> **الفرع `main` والنسخة الاحتياطية `backup/pre-reforged-main` والوسم `restore-point/pre-reforged-baseline` محفوظة جميعها عند نقطة ما قبل التطوير `ae0529c`.**
> **لا يُعدَّل مجلد `D:\SHADOW-INK\Game` الأصلي أبدًا — اختبر الفرع الجديد في مجلد منفصل!**

---

## 1. خطوات سحب الفرع وتشغيله بأمان على Windows (دون المساس بنسختك الأصلية)

افتح **PowerShell** ونفّذ الأوامر التالية لسحب الفرع داخل مجلد تجريبي منفصل (`D:\SHADOW-INK\Reforged-Test`):

```powershell
# 1. استنساخ الفرع الجديد فقط في مجلد منفصل تمامًا عن D:\SHADOW-INK\Game
New-Item -ItemType Directory -Force -Path "D:\SHADOW-INK\Reforged-Test" | Out-Null
git clone --branch reforged/v2-teravin-slice --single-branch `
    https://github.com/zla318699-sys/SHADOW-INK-REFORGED.git `
    "D:\SHADOW-INK\Reforged-Test\SHADOW-INK-REFORGED"

# 2. التحقق من الفرع وعدم وجود ملفات أسرار
Set-Location "D:\SHADOW-INK\Reforged-Test\SHADOW-INK-REFORGED"
git status -sb
git log -n 3 --oneline --decorate
```

### طريقة التشغيل (المسار الموصى به لكرت `AMD Radeon 512 MB UMA`)
- **الخيار أ (الأسرع والأكثر ملاءمة):** انقر نقرًا مزدوجًا على **`Play-ShadowInk-Compatibility.cmd`** (يفرض `--rendering-method gl_compatibility` ويسجل أي خطأ في `evidence\launch-error.log`).
  > *إن كان `Godot_v4.8-stable_win64.exe` في مسار غير `D:\SHADOW-INK\Phase-1\Engine\`، عدّل السطر `set "GODOT_EXE=..."` داخل الملف أو استخدم الخيار ب.*
- **الخيار ب (من محرر Godot 4.8):** افتح Godot 4.8 -> `Import` -> اختر `D:\SHADOW-INK\Reforged-Test\SHADOW-INK-REFORGED\project.godot` -> اضغط `F5` (المشروع مضبوط افتراضيًا على `gl_compatibility` و`1280×720`).
- **مقارنة اختيارية بـVulkan (`mobile`):** شغّل `Play-ShadowInk-Mobile.cmd` فقط لمقارنة الأداء واستهلاك `VRAM` (انتبه: في القياسات السحابية استهلك Vulkan `~2.9×–3.5×` VRAM أكثر).

> [!IMPORTANT]
> **قاعدة الموارد لجهاز `~7GB RAM`:** أغلق المتصفح والبرامج الثقيلة قبل تشغيل Godot، وحافظ على برنامج ثقيل واحد فقط في كل مرة.

---

## 2. ما يُطلب منك تجربته وتقييمه للبتّ في بوابة الخطوة 14 (`PENDING_USER_APPROVAL`)

1. **الأداء الحقيقي على جهازك (`AMD Radeon 512 MB UMA`):**
   - فعّل **`إظهار FPS`** من شاشة `الإعدادات` (مخفي افتراضيًا)، وسجّل متوسط `FPS` في القائمة الرئيسية، مدخل تيراڤين، جسر/حاجز الحبر، ومواجهة أرفان على مستويات **`Low` / `Balanced` / `High`**.
   - راقب `Task Manager > Performance` (`RAM` و`GPU Shared Memory`).
2. **تجربة اللعب كلاعب (`Section 32`):**
   - هل القتال، الصد المثالي (`Perfect Parry`)، المراوغة، `Shadow Fusion`، والإجهاز السياقي ممتعة وواضحة الاستجابة؟
   - هل الجسر والحاجز الحبريان يلتصقان بسلاسة ويمنعان السقوط المفاجئ؟
   - هل تشعر أن الظل الحي كائن مستقل (شظية تنين) لا أداة جامدة؟
   - هل أسلوب **`Full 3D Stylized Ink Wash`** وحصرية `#0D0D0F` والصوت البيئي بلا موسيقى يعطيان الإحساس المطلوب؟
3. **فحص النصوص والواجهات العربية RTL:**
   - وضوح القائمة الرئيسية **`ظلّ الحبر`**، الختم القرمزي، الـHUD المدمج، وحوارات السرد وسجل القصة.
4. **مراجعة الملاحظات البصرية الصغرى (`KI-VIS-01..05` في `KNOWN_ISSUES.md`):**
   - أبلغنا بما تريد إعطاءه أولوية في جولة الصقل (مثل الساق الخلفية للتنين في `01/05`، تداخل زاوية `09`، وتعميق الجدارية والشلال في `08`).

---

## 3. خريطة الأدلة والاختبارات المتاحة داخل هذا المستودع

| المسار | المحتوى |
| --- | --- |
| `evidence/before_baseline/` | صور ما قبل التطوير (`01..05`) + `baseline_import.log` + `baseline_tests.log` (`71/71`) + `baseline_metrics.json`. |
| `evidence/screenshots/` | الصور الـ9 النهائية (`01..09`, `1280×720` RGBA PNG) + `.import`. |
| `evidence/teravin_reforged_gameplay.mp4` | فيديو لعب فعلي `7.5s` (`225` إطارًا, `30 FPS`, `H.264 yuv420p`, `~3.86 MB`). |
| `evidence/after_reforged_metrics.json` | قياسات `opengl3` و`vulkan` لـ`01..09` (`Mesa llvmpipe` / `lavapipe`). |
| `evidence/after_tests.log` / `after_import.log` / `final_import.log` | السجلات الخام لاجتياز **`82/82 PASS, 0 FAIL`** و**`0` أخطاء استيراد**. |
| `VISUAL_REVIEW.md` · `MOBILE_PERFORMANCE.md` · `TEST_REPORT.md` · `BUILD_REPORT.md` · `KNOWN_ISSUES.md` · `DECISION_LOG.md` · `PROGRESS.md` | تقارير الحوكمة والجودة والتوثيق الكاملة للخطوة 14. |

---

## 4. أمر الاستعادة السريع (للمرجع فقط)

للعودة الفورية لحالة ما قبل `REFORGED` في أي وقت:
```powershell
git checkout main    # أو: git checkout restore-point/pre-reforged-baseline
```
**لا يتم دمج أي Pull Request ولا تصدير `Windows .exe` / `Android .apk` ولا تعديل العوالم 2–8 إلا بعد قرارك الصريح بعد الخطوة 14.**
