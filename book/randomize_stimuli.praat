# randomize_stimuli.praat
# Script 15.1：制約付きランダム化（ExperimentMFC用刺激リスト生成）
#
# 『Praatで学ぶ音声研究の方法』ch15掲載スクリプト
# https://github.com/labphonlab/praat-book-scripts
#
# Copyright (c) 2026 Takeshi Ishihara
# Released under the MIT License. See LICENSE for details.

form Stimulus Randomizer
  sentence Stimuli         vot_step01_10ms vot_step02_20ms vot_step03_30ms vot_step04_40ms vot_step05_50ms vot_step06_60ms vot_step07_70ms
  integer  N_replications  5
  integer  Max_consecutive 2
  integer  Random_seed     42
  sentence Output_mfc      experiments/stimulus_list.txt
  # 確定した提示順の記録
  sentence Order_record    experiments/stimulus_order.csv
endform

; 刺激リストをスペース区切りで配列に展開する
n_stim = 0
rest$  = stimuli$
while rest$ <> ""
  n_stim = n_stim + 1
  pos = index(rest$, " ")
  if pos > 0
    stim$[n_stim] = left$(rest$, pos - 1)
    rest$          = right$(rest$, length(rest$) - pos)
  else
    stim$[n_stim] = rest$
    rest$          = ""
  endif
endwhile

appendInfoLine: n_stim, " 種類の刺激を読み込みました"

; 全試行リストを作成する（n_stim × n_replications）
n_trials = n_stim * n_replications
for i from 1 to n_stim
  for j from 1 to n_replications
    trial_stim$[(i - 1) * n_replications + j] = stim$[i]
  endfor
endfor

; 乱数シードを固定して再現性を確保する
; 同じシードを与えれば、何度実行しても同一の並びが得られる
random_initializeWithSeedUnsafelyButPredictably (random_seed)

; 制約を満たす並びが出るまで、全体をシャッフルし直す
ok      = 0
attempt = 0
while ok = 0 and attempt < 1000
  attempt = attempt + 1
  ; Fisher-Yates シャッフル
  ; Praatのforにstep句はないため、カウンタから添字を逆算する
  for k from 1 to n_trials - 1
    i = n_trials + 1 - k
    j = randomInteger(1, i)
    tmp$ = trial_stim$[i]
    trial_stim$[i] = trial_stim$[j]
    trial_stim$[j] = tmp$
  endfor

  ; 並び全体の連続回数を調べる
  ok      = 1
  run     = 1
  longest = 1
  for i from 2 to n_trials
    if trial_stim$[i] = trial_stim$[i - 1]
      run = run + 1
    else
      run = 1
    endif
    longest = max(longest, run)
  endfor
  if longest > max_consecutive
    ok = 0
  endif
endwhile

; 制約を満たせないときは、何も書き出さずに止める
if ok = 0
  exitScript: "連続の制約を満たす並びができない。刺激数・反復数・制約を見直すこと"
endif

for s from 1 to n_stim
  n_found = 0
  for i from 1 to n_trials
    if trial_stim$[i] = stim$[s]
      n_found = n_found + 1
    endif
  endfor
  if n_found <> n_replications
    exitScript: "提示回数が合わない: ", stim$[s], " = ", n_found
  endif
  appendInfoLine: stim$[s], ": ", n_found, " 回"
endfor

; ExperimentMFCの刺激リスト部分（設定ファイルの断片）と、提示順の記録を書き出す
writeFileLine: output_mfc$, "numberOfDifferentStimuli = ", n_trials
writeFileLine: order_record$, "position,stimulus,seed"
for i from 1 to n_trials
  appendFileLine: output_mfc$, "  """, trial_stim$[i], """ """""
  appendFileLine: order_record$, i, ",", trial_stim$[i], ",", random_seed
endfor

appendInfoLine: "ランダム化完了: ", n_trials, " 試行（同一刺激の連続は最大 ", longest, " 回）"
appendInfoLine: "→ ", output_mfc$, " / ", order_record$
