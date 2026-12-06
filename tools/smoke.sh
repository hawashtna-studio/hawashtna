#!/usr/bin/env bash
# شبكة أمان «حواشتنا» — المرحلة ٠ (Safety Net)
# بتشغّل: استيراد → فحص الأصول → اختبارات المنطق → اختبار الحفظ → ٤ لقطات → مقارنة بالمرجعي
#
# الاستخدام:
#   bash tools/smoke.sh              # كل حاجة
#   FAST=1 bash tools/smoke.sh       # بدون لقطات (سريع)
#   OUT=/tmp/smoke bash tools/smoke.sh
#
# exit 0 = كله أخضر، 1 = فيه فشل

set -u
PROJ=${PROJ:-/tmp/b2}
G=${GODOT:-/downloads/godot/Godot_v4.3-stable_linux.x86_64}
OUT=${OUT:-/tmp/smoke}
FAST=${FAST:-0}
RES=1280x576
PASS=0
FAIL=0
FAILED_STEPS=""

step() {  # step <name> <cmd...>
  local name="$1"; shift
  if "$@" > "$OUT/$name.log" 2>&1; then
    echo "PASS  $name"
    PASS=$((PASS+1))
  else
    echo "FAIL  $name   (شوف $OUT/$name.log)"
    FAIL=$((FAIL+1)); FAILED_STEPS="$FAILED_STEPS $name"
  fi
}

shot() {  # shot <name> <args...>
  local name="$1"; shift
  rm -f "$OUT/$name.save.json"
  if HAW_FRESH=1 HAW_SAVE="$OUT/$name.save.json" timeout 120 \
      xvfb-run -a -s "-screen 0 1280x720x24" "$G" --path "$PROJ" \
      --rendering-method mobile --rendering-driver vulkan --resolution "$RES" \
      -- --shot "$OUT/$name.png" "$@" > "$OUT/$name.log" 2>&1; then
    if grep -q "^SHOT" "$OUT/$name.log"; then
      echo "PASS  shot:$name"; PASS=$((PASS+1))
    else
      echo "FAIL  shot:$name (مفيش SHOT في اللوج)"; FAIL=$((FAIL+1)); FAILED_STEPS="$FAILED_STEPS shot:$name"
    fi
  else
    echo "FAIL  shot:$name"; FAIL=$((FAIL+1)); FAILED_STEPS="$FAILED_STEPS shot:$name"
  fi
}

cmp_shot() {  # cmp_shot <name> [--mean M] [--big R]
  local name="$1"; shift
  if python3 "$PROJ/tools/compare_shots.py" "$PROJ/tests/baseline/$name.png" "$OUT/$name.png" "$@" > "$OUT/cmp_$name.log" 2>&1; then
    cat "$OUT/cmp_$name.log"; PASS=$((PASS+1))
  else
    cat "$OUT/cmp_$name.log"; FAIL=$((FAIL+1)); FAILED_STEPS="$FAILED_STEPS cmp:$name"
  fi
}

mkdir -p "$OUT"
echo "== smoke: $PROJ  →  $OUT"

step import bash -c "cd '$PROJ' && '$G' --headless --path . --import"
step check_sprites bash -c "cd '$PROJ' && python3 tools/check_sprites.py art | tail -3"
step save_roundtrip bash -c "rm -f '$OUT/rt.json'; cd '$PROJ' && HAW_SAVE='$OUT/rt.json' HAW_FRESH=1 '$G' --headless --path . --script res://tools/save_roundtrip.gd | tail -3"
step economy_test bash -c "rm -f '$OUT/economy.json'; cd '$PROJ' && HAW_SAVE='$OUT/economy.json' HAW_FRESH=1 '$G' --headless --path . --script res://tools/economy_test.gd | tail -2"
step rules_test bash -c "rm -f '$OUT/rules.json'; cd '$PROJ' && HAW_SAVE='$OUT/rules.json' HAW_FRESH=1 '$G' --headless --path . --script res://tools/rules_test.gd | tail -2"
step step4_test bash -c "rm -f '$OUT/step4.json'; cd '$PROJ' && HAW_SAVE='$OUT/step4.json' '$G' --headless --path . --script res://tools/step4_test.gd | tail -2"
# offline_test معطّل عن قصد: بيفتح user://save.json مباشرة (عيب موجود مسبقًا) — مش جزء من الشبكة

if [ "$FAST" = "1" ]; then
  echo "== (تخطّي اللقطات: FAST=1)"
else
  shot 01_full   --cam 10,10 --size 12
  shot 02_house  --cam 7.5,7 --size 6
  shot 03_pen    --cam 7.5,13 --size 6.5 --goats "7,13;6,13;8,13" --quiet
  shot 04_saqiya --size 6 --place "saqiya,18,14"
  cmp_shot 01_full
  cmp_shot 02_house
  # 03_pen فيها ٣ جديان متحركة: ضجيج نفس البيلد فيها مقاس 2.75/3.23٪
  # العتبة معايرة على الضجيج المقاس مش تساهل: التطابق الدقيق مضمون بـverify_art_json.py
  cmp_shot 03_pen --mean 3.5 --big 0.045
  cmp_shot 04_saqiya
fi

echo "======================================"
echo "PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ] && { echo "SMOKE: أخضر"; exit 0; } || { echo "SMOKE: فشل في:$FAILED_STEPS"; exit 1; }
