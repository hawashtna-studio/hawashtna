# خط الأساس — سلوك «حواشتنا» الحالي (Phase 1: Safety Net)

**الغرض:** تثبيت سلوك اللعبة الحالي كمرجع قبل أي فصل. أي تعديل بعد كده لازم يطلع نفس اللقطات ونفس نتائج الاختبارات.
**التاريخ:** ٦ ديسمبر ٢٠٢٦ · **آخر commit قبل الخطوة:** `7fcc5cd`
**مفيش تغيير سلوك في المرحلة دي.** الملفات المضافة كلها أدوات اختبار وتوثيق.

---

## ١. إزاي تشغّل الشبكة

```bash
bash tools/smoke.sh          # كل حاجة (٤ لقطات + مقارنة، حوالي ٤ دقايق)
FAST=1 bash tools/smoke.sh   # من غير لقطات (ثواني)
```

| الأداة | بتعمل إيه |
|---|---|
| `tools/smoke.sh` | بيشغّل كل الاختبارات واللقطات وبيطلع PASS/FAIL |
| `tools/compare_shots.py REF NEW` | مقارنة إحصائية بلقطة مرجعية |
| `tools/save_roundtrip.gd` | اختبار حفظ/استعادة مع بصمة كاملة للأنظمة |
| `tools/check_sprites.py art` | فحص الأصول (قص/هالة/خلفية) |
| `tools/offline_test.gd` | **معطّل** — عيبه متسجّل تحت (٦.١) |
| `tools/step4_test.gd` | اختبار الحفظ للعالم/الشبكة/السور |

**قاعدة أمان:** أي اختبار بيتشغّل بـ`HAW_SAVE=/tmp/...` — حفظ اللاعب الحقيقي ما يتفتحش للكتابة من أي سكربت اختبار.

---

## ٢. اللقطات المرجعية

`tests/baseline/` فيها ٤ لقطات + قناع حركة:

| الملف | الكاميرا / الرايات | بتغطي إيه |
|---|---|---|
| `01_full.png` | `--cam 10,10 --size 12` | المشهد كامل |
| `02_house.png` | `--cam 7.5,7 --size 6` | البيت + الشخصيات + الحقول |
| `03_pen.png` | `--cam 7.5,13 --size 6.5 --goats "7,13;6,13;8,13" --quiet` | الحظيرة + إخلاء الحيوانات |
| `04_saqiya.png` | `--size 6 --place "saqiya,18,14"` | الساقية (مش في المشهد الافتراضي) |
| `noise_mask.png` | — | البكسلات اللي بتتغيّر بين رندرين لنفس البيلد |

**المقارنة إحصائية مش بكسل-بكسل، وده مقصود:** المشهد فيه عناصر متحركة (مشّاؤون، مياه متحركة، أنيميشن الحيوانات). رندرين لنفس البيلد بيختلفوا في **٢٫٠٢٪** من البكسلات (mean = 0.71، أقصى فرق 221). عشان كده `compare_shots.py` بيقبل `mean ≤ 2.0` و«فرق كبير» (`>24`) لحد **٢٫٥٪**. أي كسر حقيقي (سبرايت غلط، مكان غلط، ظل ضايع) بيطلع أرقام أكبر بكتير من كده.
**الضمانة الدقيقة للتطابق في المرحلة التانية** هي مقارنة جدول البيانات نفسه (`tools/verify_art_json.py`) — مش اللقطات.

---

## ٣. سلوك الأنظمة الأساسية (مرجع)

### ItemDB
بيقرا `data/items.json`, `crops.json`, `customers.json`, `products.json`, `water.json` عند أول استخدام. `def(id)` بترجع قاموس العنصر (فاضي لو مش موجود)، `size_of(id)` بترجع `Vector2i`، `texture()` بتحمّل صورة من `art/`. **مفيش تحقق من صحة البيانات** — مفتاح غلط = قيمة افتراضية بصمت.

### GameState
`coins`, `xp`, `level`, `inventory` (id→عدد), `reserved` (حجز الطلبات), `fence_kind`. البداية: ٢٠٠ عملة، مستوى ١.
- `add_item/take_item/count/available/sell/add_coins/spend_coins/add_xp`.
- إشارات: `coins_changed`, `xp_changed`, `level_up`, `inventory_changed`, `goods_sold`.
- `to_dict()` بيرجّع **مراجع حية** للـinventory (مش نسخة).

### World
الكائنات (`PlacedObject`)، شغل الخلايا (`occupied`)، التضاريس، الحدود (`unlocked`) والتوسيع، السور (`edges`)، الشبكة (`net`: طرق/ترع/كباري).
- `add_object(type, origin, state, check, force_id)` — `check=false` بيتخطى التحقق.
- `can_place` بترفض: خارج الحدود، خلية محجوزة، ماء/محجوز، **وخلية حظيرة لو النوع حيوان**.
- إشارات: `object_added/removed/moved/changed`, `terrain_changed`, `unlocked_changed`, `expanded`, `world_reset`.

### Farm
`plant/water/harvest/progress/is_ready/needs_water/seconds_left/stage_of` + الجرة والبئر (`jar`, `well_stock`, `fill_jar`, `well_refill`).
- إشارات: `crop_planted`, `crop_ready`, `crop_harvested`, `failed`, `water_changed`, `field_dried`.

### Livestock
`feed/collect/progress/is_ready/seconds_left/capacity/free_slots`. نفس نمط Farm (تغذية ← انتظار ← جمع).
- إشارات: `animal_fed`, `product_ready`, `product_collected`, `failed`.

### Orders
توليد طلبات حسب المستوى، `deliverable_count/can_deliver/deliver`، `reserved_map()` بتحدّث `GameState.reserved`.
- إشارات: `changed`, `order_delivered`.

### Quests
مهمة أساسية (`index`, `progress`) + مهام يومية (`daily.tasks`). بتسمع ٨ إشارات من Farm/Orders/World/Livestock/GameState.
- إشارات: `changed`, `quest_completed`.

### SaveSystem
`save_game()` (**بترجع void**), `load_game() -> bool`, `delete_save()`. بيكتب tmp ثم بيحوّل القديم لـ`.bak`. حفظ تلقائي كل ١٠ ثواني لو فيه تغيير، وعند `APPLICATION_PAUSED` / `FOCUS_OUT` / `WM_CLOSE_REQUEST`. المسار من `HAW_SAVE` لو موجود.
الملف: `{version:1, last_exit_unix, game, world, orders, quests, farm}`.

### main.gd (طبقة العرض والتحكم)
- `_ready`: يبني الأرض/الماء → كاميرا → مؤشر → بوست-بروسيسنغ → HUD (جوّه SubViewport) → ربط إشارات العالم → `new_game` للأنظمة → تحميل أو `_populate` → المشّاؤون.
- `_process`: دخان الطاحونة، الطبقات المخفية، أسماء البئر/الحقول، فقاعات الحيوانات، العش.
- اللمس: `on_tap` بتفرّق بين بناء/إزالة/حيوان/بئر/حقل/اختيار/تحريك/عش.
- الفن: جدول `ART` (٨٩ مدخل) + `add_asset` (سبرايت + ظل تلامس) + `add_edge_*` للسور.
- الظل: ظل تلامس لكل أصل ما عدا قطع السور (`e_*`) وبلاطات الحقول (`f_*`)، وحلقة للحظيرة، وبلا ظل جوّه خلايا الحظيرة. أقصى شفافية ٠٫٣٠.

### hud.gd
كل الشاشات + منطق بيع (`GameState.sell` من جوّه الـUI). بيعيد رسم الـSubViewport بس لما «التوقيع» يتغيّر.

### iso_camera / walkers
كاميرا ortho بميل ٣٠° ودوران ٤٥°، سحب بإصبع وقرص بإصبعين، `trauma` للاهتزاز. المشّاؤون بيمشوا على الشبكة.

---

## ٤. نتائج خط الأساس (قبل أي تعديل)

| الاختبار | النتيجة | ملاحظات |
|---|---|---|
| `check_sprites.py art` | **٥ FAIL** من ٦٦ | `s_boat`, `s_egg`, `s_tractor`, `s_zeer` (أصول قديمة، مورا طلب سيبها) + `s_raakooba` «قص رأسي@67» — خط جوّه الرسمة نفسها، إنذار كاذب |
| `save_roundtrip.gd` | **PASS** | ٧ كائنات، عملات، مخزون، حجز، حقل مزروع، حيوان مغذّى، توسيع — ٠ فرق غير معروف |
| `step4_test.gd` | **PASS** | الطرق/الترع/الكباري/السور بترجع بعد التحميل |
| `offline_test.gd` | **FAIL (معروف)** | بيفتح `user://save.json` مباشرة، فبيفشل لما `HAW_SAVE` متظبط |
| اللقطات | **٤ لقطات مرجعية** | غير حتمية ٢٪ (عناصر متحركة) |
| الاستيراد (`--headless --import`) | **PASS** | مفيش أخطاء سكريبت |

---

## ٥. عيوب موجودة مسبقًا — مسجّلة، **مش بنصلحها في المرحلة دي**

| # | العيب | الأثر |
|---|---|---|
| ٥.١ | `save_game()` بترجع `void` مش `bool` | مفيش طريقة تعرف الحفظ نجح ولا لأ |
| ٥.٢ | `to_dict()` بترجّع **مراجع حية** مش نسخ | أي كود بياخد «بصمة» بيتأثر بتغيّر الحالة بعدها (اكتشفناه أثناء كتابة الاختبار) |
| ٥.٣ | `Orders` بتضيف خانة بعد التحميل (٣ ← ٤) | فرق معروف في اختبار الحفظ، مسجّل كـKNOWN |
| ٥.٤ | `Quests.daily.tasks[].progress` بيرجع float بعد JSON (كان int) | انزياح نوع، مش فقدان بيانات |
| ٥.٥ | `offline_test.gd` بيكتب/يقرا `user://save.json` مباشرة | خطر على حفظ اللاعب لو اتشغّل من غير `HAW_SAVE` |
| ٥.٦ | الرندر غير حتمي (~٢٪ بكسلات) | المقارنة البصرية لازم تكون إحصائية |
| ٥.٧ | `art/s_e_wall_gate.png` مقصوص من إطاره (فوق وتحت) | محتاج إعادة قص من مورا؛ مركّبش نسخة جديدة |
| ٥.٨ | `main._shadow_mm` + `_add_contact_shadow` + `_flush_shadows` كود ميت | صفر نداءات |

---

## ٦. قواعد المرحلة

1. مفيش تغيير سلوك. لو ظهر باج أثناء شغل لاحق: يتسجّل ويتصلّح في commit منفصل.
2. أي اختبار بيتشغّل على `HAW_SAVE` في `/tmp`.
3. كل commit لازم يكون قابل للرجوع (`git revert`) ومرفق بنتيجة `smoke.sh`.
4. اللقطات المرجعية ما تتغيّرش إلا بقرار موثّق من مورا.
