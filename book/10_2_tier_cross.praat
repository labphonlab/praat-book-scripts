# 10_2_tier_cross.praat
# Script 10.2：tier間照合スクリプト（完全版）
#
# 『Praatで学ぶ音声研究の方法』ch10掲載スクリプト
# https://github.com/labphonlab/praat-book-scripts
#
# Copyright (c) 2026 Takeshi Ishihara
# Released under the MIT License. See LICENSE for details.

form Tier Cross Extraction
  sentence Audio_folder    audio/
  sentence Textgrid_folder textgrids/
  integer  Phone_tier      1
  integer  Word_tier       2
  real     Floor           50
  real     Top            800
  sentence Output_csv      results/tier_cross.csv
  sentence Check_csv       results/tier_check.csv
endform

# 境界が同じとみなす差（0.1 ms）
same_s = 0.0001

writeFileLine: output_csv$,
  ... "file,word,phone,phone_n,xmin,xmax,dur_ms,f0_mean,word_n,contained"
writeFileLine: check_csv$,
  ... "file,word_n,word,edge,word_t,nearest_phone_t,diff_ms,status"

Create Strings as file list: "wavfiles", audio_folder$ + "*.wav"
n_files = Get number of strings

for i from 1 to n_files
  selectObject: "Strings wavfiles"
  filename$ = Get string: i
  basename$ = filename$ - ".wav"
  tgpath$   = textgrid_folder$ + basename$ + ".TextGrid"

  if fileReadable (tgpath$)

    audio = Read from file: audio_folder$ + filename$
    tg    = Read from file: tgpath$
    selectObject: audio
    pit   = To Pitch (filtered autocorrelation): 0, floor, top, 15, "no",
      ... 0.03, 0.09, 0.50, 0.055, 0.35, 0.14

    selectObject: tg
    n_phones = Get number of intervals: phone_tier
    n_no_word = 0

    # ① 抽出: phoneの側からたどるので、同じphoneは2回出力されない
    for p from 1 to n_phones
      selectObject: tg
      phone_label$ = Get label of interval: phone_tier, p
      if phone_label$ <> ""
        phone_xmin = Get start time of interval: phone_tier, p
        phone_xmax = Get end time of interval:   phone_tier, p
        mid = (phone_xmin + phone_xmax) / 2
        w = Get interval at time: word_tier, mid
        word_label$ = Get label of interval: word_tier, w
        if word_label$ <> ""
          word_xmin = Get start time of interval: word_tier, w
          word_xmax = Get end time of interval:   word_tier, w
          # 全体がword内に収まれば1。境界をまたぐphoneは0
          contained = 0
          if phone_xmin >= word_xmin - same_s and phone_xmax <= word_xmax + same_s
            contained = 1
          endif
          selectObject: pit
          f0_mean = Get mean: phone_xmin, phone_xmax, "Hertz"
          f0_str$ = if f0_mean <> undefined then fixed$ (f0_mean, 2) else "NA" fi
          appendFileLine: output_csv$,
            ... basename$, ",", word_label$, ",", phone_label$, ",", p, ",",
            ... fixed$ (phone_xmin, 4), ",", fixed$ (phone_xmax, 4), ",",
            ... fixed$ ((phone_xmax - phone_xmin) * 1000, 1), ",", f0_str$, ",",
            ... w, ",", contained
        else
          n_no_word = n_no_word + 1
        endif
      endif
    endfor

    # ② 検証: ラベルのあるwordの始端・終端にphone境界があるかを調べる
    selectObject: tg
    n_words = Get number of intervals: word_tier
    for w from 1 to n_words
      selectObject: tg
      word_label$ = Get label of interval: word_tier, w
      if word_label$ <> ""
        word_xmin = Get start time of interval: word_tier, w
        word_xmax = Get end time of interval:   word_tier, w
        @checkEdge: "start", word_xmin
        @checkEdge: "end", word_xmax
      endif
    endfor

    if n_no_word > 0
      appendInfoLine: basename$, ": どのwordにも属さないphone区間 ", n_no_word
    endif
    removeObject: audio, tg, pit

  else
    appendInfoLine: "スキップ（TextGridなし）: ", basename$
  endif
endfor

removeObject: "Strings wavfiles"
appendInfoLine: "完了 → ", output_csv$, " と ", check_csv$

procedure checkEdge: .edge$, .t
  selectObject: tg
  .k = Get interval at time: phone_tier, .t
  .a = Get start time of interval: phone_tier, .k
  .b = Get end time of interval: phone_tier, .k
  .near = if .t - .a <= .b - .t then .a else .b fi
  .diff_ms = (.t - .near) * 1000
  .status$ = if abs (.t - .near) <= same_s then "ok" else "mismatch" fi
  appendFileLine: check_csv$, basename$, ",", w, ",", word_label$, ",", .edge$, ",",
    ... fixed$ (.t, 4), ",", fixed$ (.near, 4), ",", fixed$ (.diff_ms, 1), ",", .status$
endproc
