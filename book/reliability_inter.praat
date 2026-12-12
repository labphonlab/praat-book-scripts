# reliability_inter.praat
# Script 5.2：inter-rater境界一致率スクリプト
#
# 『Praatで学ぶ音声研究の方法』Script 5.1掲載スクリプト
# https://github.com/labphonlab/praat-book-scripts
#
# Copyright (c) 2026 Takeshi Ishihara
# Released under the MIT License. See LICENSE for details.

form Inter-rater Boundary Agreement
  sentence Rater1_folder textgrids/rater1/
  sentence Rater2_folder textgrids/rater2/
  integer  Tier           1
  real     Tolerance_ms   20
  sentence Output_csv     results/inter_rater_agreement.csv
endform

tolerance_s = tolerance_ms / 1000

writeFileLine: output_csv$,
  ... "file,n_boundaries_r1,n_boundaries_r2,n_matched,unmatched_r1,unmatched_r2,",
  ... "precision_pct,recall_pct,f1_pct,mae_ms,max_diff_ms"

list1 = Create Strings as file list: "r1files", rater1_folder$ + "*.TextGrid"
n_files = Get number of strings

total_matched = 0
total_r1      = 0
total_r2      = 0
total_abs     = 0

for i from 1 to n_files
  selectObject: list1
  fn$ = Get string: i
  if fileReadable (rater2_folder$ + fn$)
    @boundaries: rater1_folder$ + fn$
    n1 = boundaries.n
    for j from 1 to n1
      t1 [j] = boundaries.t [j]
    endfor
    @boundaries: rater2_folder$ + fn$
    n2 = boundaries.n
    for j from 1 to n2
      t2 [j] = boundaries.t [j]
    endfor

    @matchBoundaries
    n_matched = matchBoundaries.n
    sum_diff = 0
    max_diff = 0
    for a from 1 to n1
      b = partner [a]
      if b > 0
        d = abs (t1 [a] - t2 [b]) * 1000
        sum_diff = sum_diff + d
        max_diff = max (max_diff, d)
      endif
    endfor

    # 分母が0の指標はNA。片側だけが空なら、その側の指標はNAでF1は0になる
    precision$ = "NA"
    if n1 > 0
      precision$ = fixed$ (100 * n_matched / n1, 1)
    endif
    recall$ = "NA"
    if n2 > 0
      recall$ = fixed$ (100 * n_matched / n2, 1)
    endif
    f1$ = "NA"
    if n1 + n2 > 0
      f1$ = fixed$ (200 * n_matched / (n1 + n2), 1)
    endif
    # MAEと最大差の対象は、組になった境界だけ
    mae$ = "NA"
    max$ = "NA"
    if n_matched > 0
      mae$ = fixed$ (sum_diff / n_matched, 2)
      max$ = fixed$ (max_diff, 2)
    endif
    appendFileLine: output_csv$, fn$ - ".TextGrid", ",", n1, ",", n2, ",",
      ... n_matched, ",", n1 - n_matched, ",", n2 - n_matched, ",",
      ... precision$, ",", recall$, ",", f1$, ",", mae$, ",", max$

    total_matched = total_matched + n_matched
    total_r1      = total_r1 + n1
    total_r2      = total_r2 + n2
    total_abs     = total_abs + sum_diff
  else
    appendInfoLine: "スキップ（rater2にない）: ", fn$
  endif
endfor
removeObject: list1

list2 = Create Strings as file list: "r2files", rater2_folder$ + "*.TextGrid"
n_files2 = Get number of strings
for i from 1 to n_files2
  selectObject: list2
  fn$ = Get string: i
  if not fileReadable (rater1_folder$ + fn$)
    appendInfoLine: "スキップ（rater1にない）: ", fn$
  endif
endfor
removeObject: list2

if total_r1 + total_r2 > 0
  appendInfoLine: "=== 全体: 組 ", total_matched, "（rater1 ", total_r1,
    ... " / rater2 ", total_r2, "）、F1 ",
    ... fixed$ (200 * total_matched / (total_r1 + total_r2), 1),
    ... "%（許容 ±", tolerance_ms, " ms） ==="
  if total_matched > 0
    appendInfoLine: "組になった境界のMAE: ", fixed$ (total_abs / total_matched, 2), " ms"
  endif
endif
appendInfoLine: "完了 → ", output_csv$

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
