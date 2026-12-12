# mfc_to_r.praat
# Script 15.4：ExperimentMFC結果R用CSV変換（完全版）
#
# 『Praatで学ぶ音声研究の方法』ch15掲載スクリプト
# https://github.com/labphonlab/praat-book-scripts
#
# Copyright (c) 2026 Takeshi Ishihara
# Released under the MIT License. See LICENSE for details.

form MFC to R Converter
  sentence Input_table     sessions/sp01_session01.Table
  integer  Session_number  1
  sentence Condition       condition_A
  # 反応時間の下限閾値（ms）
  real     Rt_min_ms       150
  # 反応時間の上限閾値（ms）
  real     Rt_max_ms       5000
  sentence Output_csv      results/sp01_session01_clean.csv
endform

table = Read from file: input_table$
selectObject: table
n_rows = Get number of rows
column = Get column index: "reactionTime"
if column = 0
  exitScript: "reactionTime列がない。出力ファイルの列名を確認すること"
endif

; RTの起点を確認するため、採取時のMFC設定と一緒に保存する
writeFileLine: output_csv$ + ".timing.txt", "rt_origin=check_blankWhilePlaying_in_source_MFC; reactionTime=s; rt_ms=ms"
writeFileLine: output_csv$,
  ... "subject,session,condition,trial,stimulus,vot_ms,response,reactionTime,",
  ... "response_valid,responded_pa,rt_ms,rt_valid"

n_resp_valid = 0
n_rt_valid   = 0
subject_prev$ = ""

for i from 1 to n_rows
  selectObject: table
  subject$  = Get value: i, "subject"
  stimulus$ = Get value: i, "stimulus"
  response$ = Get value: i, "response"
  rt_raw$   = Get value: i, "reactionTime"

  if subject$ <> subject_prev$
    trial = 0
    subject_prev$ = subject$
  endif
  trial = trial + 1

  ; ファイル名形式: vot_step01_10ms → 10を抽出
  # 最後の _ の次の位置
  vot_pos = rindex(stimulus$, "_") + 1
  vot_end = index(stimulus$, "ms") - 1
  vot_str$ = "NA"
  if vot_pos > 1 and vot_end >= vot_pos
    vot_str$ = mid$(stimulus$, vot_pos, vot_end - vot_pos + 1)
  endif

  ; 有効な応答は設定ファイルの category（"ba"・"pa"）だけ
  ; 空欄（保存したTableでは ?）や未知のラベルは NA にする
  response_valid = 1
  if response$ = "pa"
    responded_pa$ = "1"
  elsif response$ = "ba"
    responded_pa$ = "0"
  else
    responded_pa$ = "NA"
    response_valid = 0
  endif

  ; reactionTime は秒。0 は記録なし（無回答の試行）なので欠測にする
  rt_s     = number(rt_raw$)
  rt_str$  = "NA"
  rt_valid = 0
  if rt_s <> undefined
    if rt_s <> 0
      rt_ms   = rt_s * 1000
      rt_str$ = fixed$(rt_ms, 3)
      if rt_ms >= rt_min_ms and rt_ms <= rt_max_ms
        rt_valid = 1
      endif
    endif
  endif

  n_resp_valid = n_resp_valid + response_valid
  n_rt_valid   = n_rt_valid + rt_valid

  appendFileLine: output_csv$,
    ... subject$, ",", session_number, ",", condition$, ",",
    ... trial, ",", stimulus$, ",", vot_str$, ",", response$, ",",
    ... rt_raw$, ",", response_valid, ",", responded_pa$, ",",
    ... rt_str$, ",", rt_valid
endfor

removeObject: table
appendInfoLine: "=== 前処理完了: ", n_rows, " 試行 ==="
appendInfoLine: "応答が有効: ", n_resp_valid, " / 無効: ", n_rows - n_resp_valid
appendInfoLine: "反応時間が有効: ", n_rt_valid, " / 無効: ", n_rows - n_rt_valid
appendInfoLine: "出力 → ", output_csv$
