# utilities.praat
# 実用的なprocedureの例
#
# 『Praatで学ぶ音声研究の方法』ch09掲載スクリプト
# https://github.com/labphonlab/praat-book-scripts
#
# Copyright (c) 2026 Takeshi Ishihara
# Released under the MIT License. See LICENSE for details.

; 数値をNA文字列に変換する
procedure toStr: .val, .dec
  if .val <> undefined
    .s$ = fixed$(.val, .dec)
  else
    .s$ = "NA"
  endif
endproc

; ファイルの存在を確認して読み込む（存在しなければスキップ）
procedure safeRead: .path$
  # PraatのObject IDは正の整数なので、0を「読み込み失敗」の番兵値として使う
  .obj = 0
  if fileReadable(.path$)
    .obj = Read from file: .path$
  else
    appendInfoLine: "スキップ（ファイルなし）: ", .path$
  endif
endproc
