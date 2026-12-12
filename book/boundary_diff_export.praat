# boundary_diff_export.praat
# Script 5.3：境界位置差分のCSV出力
#
# 『Praatで学ぶ音声研究の方法』Script 5.1掲載スクリプト
# https://github.com/labphonlab/praat-book-scripts
#
# Copyright (c) 2026 Takeshi Ishihara
# Released under the MIT License. See LICENSE for details.

form Boundary Difference Export
  sentence Rater1_textgrid textgrids/rater1/sp01.TextGrid
  sentence Rater2_textgrid textgrids/rater2/sp01.TextGrid
  integer  Tier            1
  real     Tolerance_ms    20
  sentence Output_csv      results/boundary_diffs.csv
endform

tolerance_s = tolerance_ms / 1000

@boundaries: rater1_textgrid$
n1 = boundaries.n
for j from 1 to n1
  t1 [j] = boundaries.t [j]
endfor
@boundaries: rater2_textgrid$
n2 = boundaries.n
for j from 1 to n2
  t2 [j] = boundaries.t [j]
endfor

@matchBoundaries

# diff_ms は rater2 − rater1（符号付き）。相手のない境界は NA
writeFileLine: output_csv$,
  ... "boundary_r1_s,boundary_r2_s,diff_ms,abs_diff_ms,status"
for b from 1 to n2
  used2 [b] = 0
endfor
for a from 1 to n1
  b = partner [a]
  if b > 0
    used2 [b] = 1
    diff_ms = (t2 [b] - t1 [a]) * 1000
    appendFileLine: output_csv$, fixed$ (t1 [a], 4), ",", fixed$ (t2 [b], 4), ",",
      ... fixed$ (diff_ms, 2), ",", fixed$ (abs (diff_ms), 2), ",matched"
  else
    appendFileLine: output_csv$, fixed$ (t1 [a], 4), ",NA,NA,NA,unmatched_r1"
  endif
endfor
for b from 1 to n2
  if used2 [b] = 0
    appendFileLine: output_csv$, "NA,", fixed$ (t2 [b], 4), ",NA,NA,unmatched_r2"
  endif
endfor

appendInfoLine: "組 ", matchBoundaries.n, " / rater1のみ ", n1 - matchBoundaries.n,
  ... " / rater2のみ ", n2 - matchBoundaries.n, "（許容 ±", tolerance_ms, " ms）"
appendInfoLine: "差分データ出力完了 → ", output_csv$

procedure boundaries: .path$
  .tg = Read from file: .path$
  .n_int = Get number of intervals: tier
  .n = .n_int - 1
  for .j from 1 to .n
    .t [.j] = Get start time of interval: tier, .j + 1
  endfor
  removeObject: .tg
endproc

# 照合（動的計画法）。時刻順の2列では、組が交差しない解の中に最適解がある
# score [a, b] は「rater1のa番目まで、rater2のb番目まで」の最良の点数
# 点数 = 組の数 × big − 時刻差の合計（bigは時刻差の合計より必ず大きい）
procedure matchBoundaries
  .eps = 1e-9
  .big = min (n1, n2) * (tolerance_s + .eps) + 1
  for .a from 0 to n1
    score [.a, 0] = 0
  endfor
  for .b from 0 to n2
    score [0, .b] = 0
  endfor
  for .a from 1 to n1
    for .b from 1 to n2
      .best = max (score [.a - 1, .b], score [.a, .b - 1])
      .d = abs (t1 [.a] - t2 [.b])
      # 浮動小数点の誤差で「ちょうど許容幅」が外れないようにする
      if .d <= tolerance_s + .eps
        .best = max (.best, score [.a - 1, .b - 1] + .big - .d)
      endif
      score [.a, .b] = .best
    endfor
  endfor
  # 最良の点数を逆にたどって組の相手を決める（partner = 0 は相手なし）
  for .a from 1 to n1
    partner [.a] = 0
  endfor
  .n = 0
  .a = n1
  .b = n2
  while .a > 0 and .b > 0
    .d = abs (t1 [.a] - t2 [.b])
    .pair = 0
    if .d <= tolerance_s + .eps
      if score [.a, .b] = score [.a - 1, .b - 1] + .big - .d
        .pair = 1
      endif
    endif
    if .pair = 1
      partner [.a] = .b
      .n = .n + 1
      .a = .a - 1
      .b = .b - 1
    elsif score [.a, .b] = score [.a - 1, .b]
      .a = .a - 1
    else
      .b = .b - 1
    endif
  endwhile
endproc
