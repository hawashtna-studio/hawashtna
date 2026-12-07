#!/bin/sh
# اختبار الحل أ (fixed-fps 60) — ٣ تشغيلات على db3facd و٣ على 71dc1d3، متسلسل.
# كل لقطة بتسجّل: وقت التشغيل بالثواني، عدد الإطارات، time_scale، مسافة الكاميرا عن هدفها.
# الاستخدام: sh tools/time_test.sh   (من داخل worktree البيلد، أو عدّل W4/W5)
set -u
G=${GODOT:-/downloads/godot/Godot_v4.3-stable_linux.x86_64}
W4=${W4:-/tmp/w4}     # db3facd
W5=${W5:-/tmp/w5}     # 71dc1d3
OUT=${OUT:-/tmp/time}
mkdir -p "$OUT"
run_one() {  # $1=worktree $2=tag $3=index
  cd "$1" || return 1
  t0=$(date +%s)
  HAW_FRESH=1 HAW_SAVE="$OUT/s_$2_$3.json" timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" \
    "$G" --fixed-fps 60 --path . --rendering-method mobile --rendering-driver vulkan \
    --resolution 1280x576 -- --shot "$OUT/$2_$3.png" --size 6 --place "saqiya,18,14" --freeze \
    > "$OUT/log_$2_$3.txt" 2>&1
  t1=$(date +%s)
  echo "$2 $3 secs=$((t1-t0)) $(grep -h 'FRAMES=' "$OUT/log_$2_$3.txt" | tail -1)"
}
for i in 1 2 3; do run_one "$W4" b4 $i; done
for i in 1 2 3; do run_one "$W5" b5 $i; done
echo "--- comparisons (mean / big) ---"
cd /tmp/b2 || exit 1
for p in "b4_1 b4_2" "b4_1 b4_3" "b5_1 b5_2" "b5_1 b5_3" "b4_1 b5_1" "b4_1 b5_2" "b4_1 b5_3"; do
  set -- $p
  echo -n "$1 vs $2: "
  python3 tools/compare_shots.py "$OUT/$1.png" "$OUT/$2.png" --mean 0.30 --big 0.0005 2>&1 | tail -1
done
