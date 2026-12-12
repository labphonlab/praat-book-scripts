# speech_rate_batch.praat
# Script 7.2：発話速度を一括計算する
#
# 『Praatで学ぶ音声研究の方法』ch07掲載スクリプト
# https://github.com/labphonlab/praat-book-scripts
#
# Copyright (c) 2026 Takeshi Ishihara
# Released under the MIT License. See LICENSE for details.

# Unit: interval = 区間の数、mora = 拍の数（ラベルがかな表記のとき）
form Speech Rate Calculation
  sentence Textgrid_folder textgrids/
  integer  Word_tier       1
  optionmenu Unit: 1
    option interval
    option mora
  sentence Pause_labels    <sil> <FP> <breath>
  sentence Output_csv      results/speech_rate.csv
endform

writeFileLine: output_csv$,
  ... "file,unit,total_dur_s,speech_dur_s,n_units,gross_rate,articulation_rate"

Create Strings as file list: "tgfiles", textgrid_folder$ + "*.TextGrid"
selectObject: "Strings tgfiles"
n_files = Get number of strings

for i from 1 to n_files
  selectObject: "Strings tgfiles"
  filename$ = Get string: i
  basename$ = filename$ - ".TextGrid"
  tg = Read from file: textgrid_folder$ + filename$
  selectObject: tg
  total_dur  = Get total duration
  n_int      = Get number of intervals: word_tier
  speech_dur = 0
  n_units    = 0
  last_units = 0

  for j from 1 to n_int
    selectObject: tg
    label$ = Get label of interval: word_tier, j
    xmin   = Get start time of interval: word_tier, j
    xmax   = Get end time of interval:   word_tier, j
    dur    = xmax - xmin

    ; 完全一致でポーズラベルを確認する（部分一致エラーを防ぐ）
    is_pause = index(" " + pause_labels$ + " ", " " + label$ + " ") > 0

    if label$ <> "" and not is_pause
      speech_dur = speech_dur + dur
      if unit = 1
        n_here = 1
      elsif label$ = "<RPT>"
        ; 繰り返しの区間は、直前の発話と同じ拍数とする
        n_here = last_units
      else
        if index_regex(label$, "[^ぁ-ゖァ-ヶー]") > 0
          exitScript: "かな以外のラベルは拍で数えられません: ", label$
        endif
        ; 小書きの仮名（ゃ・ゅ・ょなど）は直前の仮名と合わせて1拍
        n_here = length(replace_regex$(label$, "[ゃゅょぁぃぅぇぉゎャュョァィゥェォヮ]", "", 0))
        last_units = n_here
      endif
      n_units = n_units + n_here
    endif
  endfor

  if total_dur > 0
    gross_rate$ = fixed$(n_units / total_dur, 3)
  else
    gross_rate$ = "NA"
  endif

  if speech_dur > 0
    artrate$ = fixed$(n_units / speech_dur, 3)
  else
    artrate$ = "NA"
  endif

  appendFileLine: output_csv$,
    ... basename$, ",", unit$, ",", fixed$(total_dur, 3), ",", fixed$(speech_dur, 3), ",",
    ... n_units, ",", gross_rate$, ",", artrate$

  removeObject: tg
endfor

removeObject: "Strings tgfiles"
appendInfoLine: "完了: ", n_files, " ファイルを処理 → ", output_csv$
