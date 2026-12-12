# vot_measure.praat
# VOTの測定方法
#
# 『Praatで学ぶ音声研究の方法』ch04掲載スクリプト
# https://github.com/labphonlab/praat-book-scripts
#
# Copyright (c) 2026 Takeshi Ishihara
# Released under the MIT License. See LICENSE for details.

form VOT Measurement
  sentence Textgrid_folder textgrids/
  integer  Token_tier      1
  integer  Burst_tier      2
  integer  Voicing_tier    3
  sentence Output_csv      results/vot.csv
endform

writeFileLine: output_csv$, "file,token,burst_t,voice_onset_t,vot_ms,vot_sign,status"

Create Strings as file list: "tgfiles", textgrid_folder$ + "*.TextGrid"
n_files = Get number of strings

for i from 1 to n_files
  selectObject: "Strings tgfiles"
  fn$ = Get string: i
  stem$ = fn$ - ".TextGrid"
  tg = Read from file: textgrid_folder$ + fn$
  n_tokens = Get number of intervals: token_tier
  seen$ = newline$
  n_burst_used = 0
  n_onset_used = 0

  for j from 1 to n_tokens
    selectObject: tg
    token$ = Get label of interval: token_tier, j
    if token$ <> ""
      if index (seen$, newline$ + token$ + newline$) > 0
        exitScript: fn$, ": トークンIDが重複している: ", token$
      endif
      seen$ = seen$ + token$ + newline$
      tmin = Get start time of interval: token_tier, j
      tmax = Get end time of interval: token_tier, j

      # この区間（開始 <= t < 終了）に入る点だけを対応の候補にする
      @pointsInside: burst_tier, tmin, tmax
      n_b = pointsInside.n
      t_b = pointsInside.t
      lab_b$ = pointsInside.label$
      @pointsInside: voicing_tier, tmin, tmax
      n_v = pointsInside.n
      t_v = pointsInside.t
      lab_v$ = pointsInside.label$
      n_burst_used = n_burst_used + n_b
      n_onset_used = n_onset_used + n_v
      # 1対1にならないもの、判断を保留したものは値を出さない
      if n_b = 0
        status$ = "no_burst"
      elsif n_b > 1
        status$ = "multiple_burst"
      elsif n_v = 0
        status$ = "no_onset"
      elsif n_v > 1
        status$ = "multiple_onset"
      elsif lab_b$ = "?" or lab_v$ = "?"
        status$ = "uncertain"
      elsif lab_v$ <> "pv" and lab_v$ <> "vo"
        status$ = "unknown_label"
      elsif (lab_v$ = "pv" and t_v >= t_b) or (lab_v$ = "vo" and t_v < t_b)
        status$ = "label_mismatch"
      else
        status$ = "ok"
      endif

      burst$ = "NA"
      onset$ = "NA"
      vot$ = "NA"
      sign$ = "NA"
      if n_b = 1
        burst$ = fixed$ (t_b, 4)
      endif
      if n_v = 1
        onset$ = fixed$ (t_v, 4)
      endif
      if status$ = "ok"
        vot_ms = (t_v - t_b) * 1000
        vot$ = fixed$ (vot_ms, 2)
        if vot_ms > 0
          sign$ = "positive"
        elsif vot_ms < 0
          sign$ = "prevoiced"
        else
          sign$ = "zero"
        endif
      endif
      appendFileLine: output_csv$, stem$, ",", token$, ",",
        ... burst$, ",", onset$, ",", vot$, ",", sign$, ",", status$
    endif
  endfor

  # どのトークン区間にも入らない点は、黙って捨てずに知らせる
  selectObject: tg
  n_out_b = Get number of points: burst_tier
  n_out_b = n_out_b - n_burst_used
  n_out_v = Get number of points: voicing_tier
  n_out_v = n_out_v - n_onset_used
  if n_out_b > 0 or n_out_v > 0
    appendInfoLine: "注意 ", fn$, ": トークン区間の外の点 burst=", n_out_b,
      ... " voice_onset=", n_out_v
  endif
  removeObject: tg
endfor

removeObject: "Strings tgfiles"
appendInfoLine: "完了: ", n_files, " ファイル → ", output_csv$

procedure pointsInside: .tier, .tmin, .tmax
  selectObject: tg
  .n = 0
  .t = 0
  .label$ = ""
  .np = Get number of points: .tier
  for .k from 1 to .np
    .x = Get time of point: .tier, .k
    if .x >= .tmin and .x < .tmax
      .n = .n + 1
      .t = .x
      .label$ = Get label of point: .tier, .k
    endif
  endfor
endproc
