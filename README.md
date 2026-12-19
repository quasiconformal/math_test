# 一般 Springer 対応と一般 Green 関数の計算例

有限体上の \(\mathrm{GL}_n\) と \(\mathrm{Sp}_{2n}\) について、Levi 部分群、冪単類、同変局所系、一般 Springer 対応、IC 複体の跡関数、一般 Green 関数、冪単既約指標の冪単元上の値を**ブラウザ上で操作して表示**する例です。計算には [Chevie.jl](https://jmichel7.github.io/Chevie.jl/stable/) を使います。

**出力の範囲**：最後の指標表に並ぶのは冪単既約指標です。有限群の全既約指標を含む指標表ではありません。Chevie.jl は 1.0 未満の研究用ライブラリなので、このリポジトリでは `Project.toml` と `Manifest.toml` に依存関係を記録します。

## Windows 11 での導入

1. PowerShell でリポジトリを取得します（Git が必要です）。Git がない場合は GitHub の **Code → Download ZIP** で取得し、展開したフォルダーで次の `setup.ps1` を実行できます。

   ```powershell
   git clone https://github.com/quasiconformal/math_test.git
   cd math_test
   .\setup.ps1
   ```

   `setup.ps1` は Julia がなければ `winget` と Microsoft Store から Juliaup を導入し、Julia 1.10 と Julia パッケージを準備します。管理者権限を要求しません。既存の Julia 1.10 があれば利用します。Store や `winget` が使えない PC では [Julia 公式の Windows 導入手順](https://julialang.org/install/) からユーザー権限で導入して再実行してください。PATH が反映されないときも新しい PowerShell で再実行します。

   PowerShell の実行ポリシーで止まる場合は、現在の起動に限って次を実行します。

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
   ```

2. ブラウザ画面を起動します。

   ```powershell
   .\start.ps1
   ```

   表示された `http://127.0.0.1:8080/` をブラウザで開き、群、\(n\)、\(q\) を選んで計算します。サーバーは使用中の PC からだけ接続できます。停止は PowerShell の `Ctrl+C` です。ポートを変える場合は起動コマンドに `-Port 8081` を追加します。

3. コマンド行で確認する場合は、Juliaup 利用時に次を実行します。

   ```powershell
   julia +1.10 --pkgimages=no --project=. .\generalized_green.jl gl 3 5
   julia +1.10 --pkgimages=no --project=. .\generalized_green.jl sp 2 5
   ```

   Juliaup を利用しない場合は `+1.10` を外します。最初の引数は `gl` または `sp`、次が \(n\)、最後が有限体の元の個数 \(q\) です。`sp 2 5` は \(\mathrm{Sp}_4(\mathbf F_5)\) を意味します。\(q\) は素数冪を指定します。現段階では \(\mathrm{Sp}_{2n}\) に対して \(q\) を奇数に限定します。ブラウザ画面では計算量のため \(n\leq 8\)、\(q\leq 10000\) としています。

### Smart App Control により事前コンパイルが止まる場合

Julia のパッケージキャッシュに作られる未署名の DLL がブロックされる場合があります。`setup.ps1` と `start.ps1` は `--pkgimages=no` を使用し、この DLL キャッシュを作成・読み込みせずに実行します。既に Julia を導入している場合は、リポジトリで `git pull` してから `setup.ps1` を再実行してください。起動時のコンパイルは遅くなる場合があります。Smart App Control を無効にする操作は必要ありません。

## 出力の読み方

- **Springer 系列**：各系列の起点になる Levi \(L\)、その冪単類とカスピダル局所系、相対 Weyl 群 \(W_G(L)\) を表示します。さらに \(W_G(L)\) の既約指標と \(G\) の「冪単類・局所系」の組との対応を列挙します。
- **IC 係数**：局所系の跡関数 \(Y_\phi\) による IC 複体の跡関数 \(X_\chi\) の展開係数を、\(q\) の式と指定値の両方で表示します。
- **一般 Green 関数**：一般 Springer 系列から得られる関数を有理冪単共役類ごとに表示します。最初の系列は通常の Green 関数です。
- **冪単既約指標**：その指標の有理冪単共役類上での値を表示します。

ブラウザ画面には指定した \(q\) での具体的な値を表示します。表のセルの色は符号と値の大きさを示します。行名や Springer 系列で絞り込み、表を CSV で保存できます。コマンド行では \(q\) を変数とする式も表示します。幾何的冪単類と、有限群内の有理冪単共役類は区別して表示します。

例えば \(\mathrm{GL}_3(\mathbf F_5)\) の冪単既約指標の値は次のとおりです。

| 指標 | \(1^3\) | \((2,1)\) | \((3)\) |
| --- | ---: | ---: | ---: |
| 自明 | 1 | 1 | 1 |
| 次数 30 | 30 | 5 | 0 |
| Steinberg | 125 | 0 | 0 |

\(\mathrm{GL}_n\) では局所系は主 Springer 系列に入ります。\(\mathrm{Sp}_4\) の場合、7 個の「冪単類・局所系」の組は、トーラスを Levi とする系列の 5 個と、\(\mathrm{Sp}_2\times\mathrm{GL}_1\) を Levi とする系列の 2 個に分かれます。

## 依存ライブラリと検証

Chevie.jl は計算を具体化するための Julia 実装です。一般的な有限簡約群全体での正しさを、この例だけから主張しません。`generalized_green.jl` の冒頭に、固定した Chevie.jl と Julia 1.10 の間で実際に確認した 3 箇所の互換処理を明記しています。計算が未実装の場合はエラーを表示します。

`test/runtests.jl` では、\(\mathrm{GL}_3(\mathbf F_4)\)、\(\mathrm{GL}_3(\mathbf F_5)\)、\(\mathrm{Sp}_4(\mathbf F_3)\)、\(\mathrm{Sp}_4(\mathbf F_5)\) の系列数・対応の被覆・選んだ指標値と、ブラウザが使う HTTP 応答を検算します。GitHub Actions は Windows で同じテストを実行します。その他の群や値では別途検算が必要です。

## 参照

- [Chevie.jl: Unipotent classes](https://jmichel7.github.io/Chevie.jl/stable/ucl/)：`UnipotentClasses`、`ICCTable`、`GreenTable`、`UnipotentValues` の説明。
- [T. Shoji, Generalized Green Functions and Unipotent Classes for Finite Reductive Groups II](https://www.math.nagoya-u.ac.jp/~shoji/papers/uclass2.pdf)：シンプレクティック群の系列と一般 Green 関数。
