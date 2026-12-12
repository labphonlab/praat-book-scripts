# script_8_4_batch_full.praat
# Script 8.4：エラーハンドリング付き完全版batch template
#
# 『Praatで学ぶ音声研究の方法』ch08掲載スクリプト
# https://github.com/labphonlab/praat-book-scripts
#
# Copyright (c) 2026 Takeshi Ishihara
# Released under the MIT License. See LICENSE for details.

form Batch Processing Full
  sentence Audio_folder audio/
  sentence Output_csv   results/output.csv
  sentence Error_log    results/errors.csv
  real     Floor        50
  real     Top         800
endform

; 出力を作ったときの設定を別ファイルに残し、違う設定の行が混ざらないようにする
settings$ = "schema=2 audio=" + audio_folder$ + " floor=" + string$(floor) + " top=" + string$(top)
settings_file$ = output_csv$ + ".settings.txt"
if fileReadable(output_csv$)
  old$ = ""
  if fileReadable(settings_file$)
    old$ = readFile$(settings_file$)
  endif
  if old$ <> settings$ + newline$
    exitScript: "出力の設定が今回と違うか記録がありません。別の出力名にしてください"
  endif
else
  writeFileLine: settings_file$, settings$
  writeFileLine: output_csv$, "filename,duration_s,f0_mean,f0_sd,status"
endif
; エラーログは今回の実行分だけを書く（失敗したファイルは次の実行で試し直す）
writeFileLine: error_log$, "filename,message"

; 出力CSVを「処理済み」の記録として読む
done$ = readFile$(output_csv$)
; 最後が改行でなければ、行の書き出しの途中で切れている
if right$(done$, 1) <> newline$
  exitScript: "出力の最後の行が欠けています。その行を消してから再実行してください"
endif

Create Strings as file list: "wavfiles", audio_folder$ + "*.wav"
selectObject: "Strings wavfiles"
n = Get number of strings
n_ok    = 0
n_skip  = 0
n_error = 0

appendInfoLine: "=== batch処理開始: ", n, " ファイル ==="

for i from 1 to n
  selectObject: "Strings wavfiles"
  filename$ = Get string: i
  ; 末尾の ".wav" だけを取り除く
  basename$ = filename$ - ".wav"

  ; 名前にカンマがあるとCSVの列がずれ、照合も誤る
  if index(basename$, ",") > 0
    appendFileLine: error_log$, """", basename$, """,ファイル名にカンマがあります"
    n_error = n_error + 1
    goto next_file
  endif

  ; 行の先頭から最初のカンマまでが完全に一致するときだけ飛ばす
  if index(done$, newline$ + basename$ + ",") > 0
    n_skip = n_skip + 1
    goto next_file
  endif

  appendInfoLine: i, "/", n, ": ", basename$

  ; 読み込みの失敗は記録して次へ進む（この時点の選択はStrings）
  nocheck Read from file: audio_folder$ + filename$
  if numberOfSelected("Sound") = 0
    appendFileLine: error_log$, basename$, ",ファイルを読み込めません"
    n_error = n_error + 1
    goto next_file
  endif
  snd = selected("Sound")
  dur = Get total duration

  ; Pitch生成に失敗したファイルは、次回に再試行する
  nocheck To Pitch (filtered autocorrelation): 0, floor, top, 15, "no", 0.03, 0.09, 0.50, 0.055, 0.35, 0.14
  if numberOfSelected("Pitch") = 0
    appendFileLine: error_log$, basename$, ",Pitchを生成できません"
    removeObject: snd
    n_error = n_error + 1
    goto next_file
  endif
  pit = selected("Pitch")
  n_voiced = Count voiced frames
  f0_mean = Get mean: 0, 0, "Hertz"
  f0_sd   = Get standard deviation: 0, 0, "Hertz"
  removeObject: pit
  status$ = "ok"
  if n_voiced = 0
    status$ = "no_voiced_frames"
  elsif n_voiced = 1
    status$ = "single_voiced_frame"
  endif

  f0_mean$ = if f0_mean <> undefined then fixed$(f0_mean, 2) else "NA" fi
  f0_sd$   = if f0_sd   <> undefined then fixed$(f0_sd,   2) else "NA" fi

  ; 1ファイルの結果は1回の書き出しで1行にする。この行が処理済みの記録になる
  appendFileLine: output_csv$,
    ... basename$, ",", fixed$(dur, 4), ",", f0_mean$, ",", f0_sd$, ",", status$

  removeObject: snd
  n_ok = n_ok + 1

  label next_file
  ; （スキップ・エラーはここへ）
endfor

removeObject: "Strings wavfiles"

; 出力の行数（見出しを除く）とエラー件数の和は、入力ファイル数と合うはず
done$ = readFile$(output_csv$)
n_rows = length(done$) - length(replace$(done$, newline$, "", 0)) - 1

appendInfoLine: "=== 完了 ==="
appendInfoLine: "今回処理: ", n_ok, " / 処理済みで省略: ", n_skip, " / エラー: ", n_error
appendInfoLine: "入力: ", n, " / 出力の行: ", n_rows, " / エラー: ", n_error
if n_rows + n_error <> n
  appendInfoLine: "⚠️ 件数が合いません。入力フォルダと出力を確認してください"
endif
