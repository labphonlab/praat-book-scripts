# include_example.praat
# 実用的なprocedureの例
#
# 『Praatで学ぶ音声研究の方法』ch09掲載スクリプト
# https://github.com/labphonlab/praat-book-scripts
#
# Copyright (c) 2026 Takeshi Ishihara
# Released under the MIT License. See LICENSE for details.

include utilities.praat

@safeRead: "audio/sp01_a.wav"
if safeRead.obj <> 0
  snd = safeRead.obj
  selectObject: snd
  dur = Get total duration
  @toStr: dur, 3
  appendInfoLine: "持続時間: ", toStr.s$, " s"
  removeObject: snd
endif

# 例2：別のスクリプトを、formの値を渡して実行する（第8章のScript 8.2）
runScript: "script_8_2_duration.praat", "audio/", "results/durations.csv"
