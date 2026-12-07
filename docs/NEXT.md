# NEXT (2026-12-07 4:27)

## خلص في الرن ده
- تدرّج لون المزارع (×1.06/×0.92/×0.80) — كوميت 598fd09.
- char2 + eltayeb + abulqasim اتركبوا: أطلس 448×320 لكل واحد، clips idle/walk/jump + حركة شغل
  (char2: water_down + work_down على نفس الصف؛ eltayeb/abulqasim: work_down)، كلهم pixel_size 0.030755،
  anchor 0.994، 4 fps. `data/animations.json` فيه char2/eltayeb/abulqasim.
- `scripts/walker_manager.gd` IDS = ["char","char2","eltayeb","abulqasim"].
- `tools/charshot.gd`: `--ids char,char2` بيرصّ أكتر من أكتور جنب بعض (مسافة خليتين)، و`--nowalk` بيشيل الـwalkers.

## عيب لسه مفتوح (مهم)
أي أكتور واقف **ورا** سبرايت البيت/الليوان بيطلع باهت وشبه شفاف (اتشاف في
`/downloads/pair_two_zoom.png` و`/downloads/char_solo_zoom.png`). ده على الأغلب أصل المشكلة اللي
مورا سماها «فاتحة ومسطحة». السبب المرجّح: سبرايت البيت بيتخلط فوق الأكتور (blending/depth) —
محتاج فحص في `add_asset`/`_spawn_view` (alpha_cut / render_priority / depth_draw) للبيت مقابل الأكتور.

## اللي بعده
1. char3 و char4 لما ييجوا (نفس الخطوات: أطلس 4 صفوف × 8، animations.json، IDS).
2. لقطة جماعية للخمسة (charshot --ids char,char2,eltayeb,abulqasim,char3 — بعد إضافة الخمسة).
3. عيب البهتان/الشفافية ورا البيت.
4. باقي بنود خطة occ-fence-item: السور والبوابة أيتم، drawn_registry، الكوبري/البيضة/العش، فحص التغطية، الأرقام الأربعة، backup/commit/tag.
