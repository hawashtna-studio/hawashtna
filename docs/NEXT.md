# NEXT (2026-12-07 4:31)

## حالة الفرع occ-fence-item (آخر كوميت 1317ef3)
- الست شخصيات على الأطلس الجديد: char, char2, eltayeb, abulqasim, char3, char4 — كلهم 448×320، خلية 56×80،
  pixel_size 0.030755، anchor 0.994، 4fps، idle/walk/jump + work (char2: water_down + work_down).
  data/animations.json فيه الستة، و scripts/walker_manager.gd IDS = الستة.
- tools/charshot.gd: --ids a,b,c (رص 3 في الصف)، --nowalk، --hidehouse، --clip none (كادر فاضي من الأكتورات).
- تدرّج لون المزارع مطبّق (×1.06/×0.92/×0.80 على البكسلات المعتمة).

## أول حاجة في الرن الجاي: تشخيص الشخصية الباهتة (npc ثابت)
القياس: alpha على بكسلات الأكتور = 255 (صلب)؛ اللي بيطلع باهت هو سبرايت ثابت نوعه npc
(items.json: char/char2/char3/char4 بتكستشرات s_char*.png). الدليل /downloads/nohouse_zoom.png:
بعد شيل البيت من الكادر، الشخصية الباهتة لسه موجودة ووشها بعيد، وجنبها الأكتور المتحرك صلب.
المطلوب: نشيل مسار الـnpc الثابت من المشهد أو نوصّله بالأطلس المتحرك. ممنوع أي grading يعوّض.

## باقي الطلبات من الأب (بعد التشخيص)
1. تنزيل fixed-fps 60 + --nowalk على الفرع الرئيسي.
2. FRAMES و camdist في سطر اللوج في scripts/shot.gd.
3. تأكيد إن اللعب العادي مش متأثر بـ --nowalk.
4. باقي بنود occ-fence-item: السور والبوابة أيتم، data/drawn_registry.json (actor/ui)، الكوبري/البيضة/العش
   (العش World object على 12,13)، فحص التغطية UNREGISTERED=0 + فرق footprint=0، الأرقام الأربعة + صورة نفس الكادر،
   وبعدهم tools/backup.sh "وصف" + commit + tag.
5. لقطة أنضف للستة في مكان فاضي (اختياري لو طلبها الأب).
