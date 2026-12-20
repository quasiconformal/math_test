# 一般 Springer 対応と一般 Green 関数の計算例

有限体上の \(\mathrm{GL}_n\)、\(\mathrm{Sp}_{2n}\)、\(G_2\) について、Levi 部分群、冪単類、同変局所系、一般 Springer 対応、IC 複体の跡関数、一般 Green 関数、冪単既約指標の冪単元上の値を**ブラウザ上で操作して表示**する例です。計算には [Chevie.jl](https://jmichel7.github.io/Chevie.jl/stable/) を使います。

**出力の範囲**：Green 関数の画面は冪単類上の関数を示します。全既約指標・全共役類の値の導出は、第一段階として \(\mathrm{GL}_2\) で実装しました。任意の許容された素数冪 \(q\) について、指標と共役類のパラメータを指定すれば一値の正確な円分数式を得られます。\(q\in\{2,3,4,5,7,8,9,11,13\}\) では全行・全列の索引と簡約済みの値を同梱し、全セルを GAP の既知表と照合済みです。\(\mathrm{GL}_3,\mathrm{Sp}_4,G_2\) 等の全指標表とその導出は今後の対象です。Chevie.jl の依存関係は `Project.toml` と `Manifest.toml` に固定します。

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

   表示された `http://127.0.0.1:8080/` をブラウザで開き、群、\(n\)、\(q\) を選んで計算します。結果は画面上部のタブで「冪単類と局所系」「一般 Springer 対応」「Green 関数と指標値の関係」「関数とその値」を切り替えます。\(\mathrm{GL}_2\) には「全指標表」も表示します。\(G_2\) では階数 \(n=2\) に固定し、現段階では標数 \(p\geq5\) かつ \(q\equiv1\pmod3\) に限定します（例：\(q=7\)）。サーバーは使用中の PC からだけ接続できます。停止は PowerShell の `Ctrl+C` です。ポートを変える場合は起動コマンドに `-Port 8081` を追加します。

   計算結果は群・\(n\)・\(q\) ごとに `.cache` フォルダーへ保存します。同じ条件ならブラウザを閉じても、サーバーを再起動しても再計算せずに読み込みます。計算コードまたは依存ライブラリの固定版が変わると、別のキャッシュとして再計算します。画面には「計算・メモリから再表示・ディスクから読み込み」を区別して表示します。古いキャッシュは削除してかまいません。

   \(\mathrm{GL}_2\) の小さい \(q\) の全指標表は検証済みの正確な円分数データを同梱しているため、Windows に GAP を追加インストールする必要はありません。指標と共役類を選んで一つの値と導出を読み、必要なら選んだ行または列を 15 件ずつ表示します。全表を一度に画面描画せず、CSV に保存できます。同梱範囲外の \(q\) では指数を指定して一値を式から計算します。

3. コマンド行で確認する場合は、Juliaup 利用時に次を実行します。

   ```powershell
   julia +1.10 --pkgimages=no --project=. .\generalized_green.jl gl 3 5
   julia +1.10 --pkgimages=no --project=. .\generalized_green.jl sp 2 5
   ```

   Juliaup を利用しない場合は `+1.10` を外します。最初の引数は `gl` または `sp`、次が \(n\)、最後が有限体の元の個数 \(q\) です。`sp 2 5` は \(\mathrm{Sp}_4(\mathbf F_5)\) を意味します。\(q\) は素数冪を指定します。現段階では \(\mathrm{Sp}_{2n}\) に対して \(q\) を奇数に限定します。ブラウザ画面では計算量のため \(n\leq 8\)、\(q\leq 10000\) としています。

### Smart App Control により事前コンパイルが止まる場合

Julia のパッケージキャッシュに作られる未署名の DLL がブロックされる場合があります。`setup.ps1` と `start.ps1` は `--pkgimages=no` を使用し、この DLL キャッシュを作成・読み込みせずに実行します。既に Julia を導入している場合は、リポジトリで `git pull` してから `setup.ps1` を再実行してください。起動時のコンパイルは遅くなる場合があります。Smart App Control を無効にする操作は必要ありません。

## 出力の読み方

分割 \(\lambda\) は冪単元の Jordan ブロックの大きさです。\(C_\lambda\) は代数閉包上の幾何的冪単類で、\(A(u)=C_G(u)/C_G(u)^\circ\) は代表元 \(u\) の中心化群の成分群です。\(C_\lambda\) 上の同変局所系 \(\mathcal L_\rho\) は \(A(u)\) の既約表現 \(\rho\) で指定します。画面の表はその \(\rho\) が成分群の各共役類 \(a_j\) で取る値も示します。有理冪単共役類 \(u_{\lambda,a_j}\) は、同じ \(C_\lambda\) に属していても別の列になります。

- **一般 Springer 対応**：系列の起点は Levi \(L\) のカスピダルデータ \((C_L,\mathcal E_L)\) です。相対 Weyl 群 \(W_G(L)=N_G(L)/L\) の既約表現 \(\chi\) と、\(G\) の \((C_\lambda,\mathcal L_\rho)\) の組との対応を系列ごとに列挙します。
- **Levi 部分群の全候補**：まず \(G\) 共役を除くすべての Levi を列挙し、それぞれにカスピダル対があるか、対応する系列番号を表示します。\(G\) 自身も Levi に含めます。例えば \(\mathrm{Sp}_6\) の \(\mathrm{Sp}_4\times\mathrm{GL}_1\) は候補ですが、カスピダル対がないため系列の起点にはなりません。一方、\(\mathrm{Sp}_6=G\) のカスピダル対は系列を作ります。
- **IC 展開係数**：局所系の跡関数を \(Y_\phi\) と書くと、行 \(X_\chi\)、列 \(Y_\phi\) のセルは \(X_\chi=\sum_\phi P_{\chi,\phi}(q)Y_\phi\) の係数 \(P_{\chi,\phi}(q)\) です。
- **正規化 IC 跡関数**：行 \(\widetilde X_\chi\)、列 \(u_{\lambda,a_j}\) のセルは \(\widetilde X_\chi(u_{\lambda,a_j};q)\) です。正規化は Chevie.jl の `XTable` の規約に従います。
- **一般 Green 関数**：系列 \(I\) と相対 Weyl 群の共役類 \(w\) を固定した行 \(Q^I_{wF}\) は関数です。各列のセルに次の式を表示します。

  \[
  Q^I_{wF}(u_{\lambda,a_j};q)
  =\sum_{\chi\in\operatorname{Irr}(W_G(L))}
  \chi(wF)\widetilde X^I_\chi(u_{\lambda,a_j};q).
  \]

  主系列 \(L=T\) では通常の Green 関数になります。
- **冪単既約指標**：\(G(\mathbf F_q)\) の冪単既約指標 \(\chi\) と有理冪単共役類 \(u_{\lambda,a_j}\) に対し、\(\chi(u_{\lambda,a_j})\) を表示します。全既約指標を含む指標表ではありません。

一般 Green 関数のセルを選ぶと、**その値を使って求める冪単既約指標の値**を選択できます。同じ冪単元での Green 値を係数付きで足す式と、その指標値表の該当セルへの移動ボタンを表示します。選択した Green 関数が表示中の冪単既約指標に寄与しない場合は、その係数がすべて 0 と明示します。正規化 IC 跡関数から Green 値を作る計算は、同じパネル内の折りたたみ項目で確認できます。指標値のセルを選んだ場合は、Chevie.jl の `UnipotentValues` が使う Fourier 行列と、各 Springer 系列の相対 Weyl 群指標表の逆変換を合成した係数も表示します。この導出表示は GLₙ、Sp₂ₙ、G₂ に共通で、特定の階数専用ではありません。

\(\mathrm{Sp}_4\) の非主 Springer 系列の一般 Green 関数も計算して表示します。ただし、Chevie.jl のこの例では**冪単既約指標に対する非主系列の係数は 0** です。画面の導出表示にはそのことを明記します。非主系列の存在と、冪単既約指標への寄与を混同しません。

**Green 関数から指標値へ**：\(\mathrm{GL}_n\) では \(W=S_n\) とすると、冪単元 \(u\) について次の等式が成り立ちます。\(\chi^W_\lambda\) は \(S_n\) の既約指標、\([w]\) は \(w\) の共役類です。

\[
\chi_\lambda(u)
=\sum_{[w]\subset S_n}\frac{|[w]|}{n!}\,\chi^W_\lambda(w)Q_w(u).
\]

全共役類を扱う際は、\(g=su\) を半単純部分 \(s\) と冪単部分 \(u\) に分けます。\(\mathrm{GL}_2\) では半単純元の中心化群 \(C_G(s)\) が連結で、Deligne–Lusztig の指標公式は次の形です。

\[
R_T^G(\theta)(su)
=\frac{1}{|C_G(s)^F|}
\sum_{\substack{x\in G^F\\x^{-1}sx\in T^F}}
\theta(x^{-1}sx)\,Q_{xTx^{-1}}^{C_G(s)}(u).
\]

\(\mathrm{GL}_2\) では分裂トーラスと非分裂トーラスを用い、スカラー \(s=aI\) のとき、それぞれの Green 値は \(u=1\) で \(q+1,1-q\)、正則冪単元で \(1,1\) です。スカラー以外の半単純元では中心化群がトーラスとなり、その単位元での Green 値は \(1\) です。二種類の Deligne–Lusztig 指標を \(R_{\mathrm{spl}},R_{\mathrm{ns}}\) と書けば、全既約指標は次の四系列で得られます。

| 系列 | Deligne–Lusztig 指標からの構成 |
| --- | --- |
| 行列式指標 \(\delta\circ\det\) | \((R_{\mathrm{spl}}(\delta,\delta)+R_{\mathrm{ns}}(\delta\circ N))/2\) |
| Steinberg の捻り \(\mathrm{St}\otimes(\delta\circ\det)\) | \((R_{\mathrm{spl}}(\delta,\delta)-R_{\mathrm{ns}}(\delta\circ N))/2\) |
| 主系列 \(\alpha\ne\beta\) | \(R_{\mathrm{spl}}(\alpha,\beta)\) |
| カスピダル系列 \(\theta\ne\theta^q\) | \(-R_{\mathrm{ns}}(\theta)\) |

ここで \(N:\mathbf F_{q^2}^{\times}\to\mathbf F_q^{\times}\) はノルムです。ブラウザで \(\mathrm{GL}_2\) のセルを選ぶと、その共役類の \(s,u\)、使った Green 値、トーラス指標の円分数、二つの \(R\) の値、最後の和を順に示します。例えば \(q=5\) の単位元では \(R_{\mathrm{spl}}=6\)、\(R_{\mathrm{ns}}=-4\) なので、自明指標は \((6-4)/2=1\)、Steinberg 指標は \((6+4)/2=5\) です。

例えば \(\mathrm{GL}_3\) の \(S_3\) の共役類 \((1,1,1),(2,1),(3)\) に対し、符号表現に対応する冪単指標は \((Q_{(1,1,1)}-3Q_{(2,1)}+2Q_{(3)})/6\) です。\(\mathrm{Sp}_{2n}\) と \(G_2\) では一般 Springer 系列ごとに \(Q^I_w=\sum_\psi\psi(w)\widetilde X^I_\psi\) を計算した後、Chevie.jl が採用する Lusztig の Fourier 係数を使って冪単既約指標値を得ます。画面ではセルごとに両変換の係数と値を追えます。

ブラウザのセル上段は \(q\) を変数とする式、下段は選択した \(q\) での値です。色は指定値の符号と絶対値を示します。行名や系列で絞り込み、式と値の両方を CSV で保存できます。

例えば \(\mathrm{GL}_3\) の主系列に属する \(w=(1,1,1)\) の Green 関数は、恒等元の列で \(q^3+2q^2+2q+1\)、分割 \((2,1)\) の列で \(2q+1\)、分割 \((3)\) の列で \(1\) です。\(q=5\) を代入すると \(186,11,1\) になります。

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

GAP の CI は \(\mathrm{GL}_2\) の全セルを上記の公式で計算し、[CTblLib の既知表](https://docs.gap-system.org/pkg/ctbllib/doc/chap4_mj.html)と各値を厳密比較してから `data/` の JSON を生成します。\(\mathrm{GL}_2\) 以外の全表は現段階のブラウザ機能には含めません。

## 参照

- [Chevie.jl: Unipotent classes](https://jmichel7.github.io/Chevie.jl/stable/ucl/)：`UnipotentClasses`、`ICCTable`、`GreenTable`、`UnipotentValues` の説明。
- [T. Shoji, Generalized Green Functions and Unipotent Classes for Finite Reductive Groups II](https://www.math.nagoya-u.ac.jp/~shoji/papers/uclass2.pdf)：シンプレクティック群の系列と一般 Green 関数。
- [Deligne–Lusztig の指標公式（講義資料）](https://www.math.uni-bielefeld.de/birep/activities/topics/files/ss06-waldmueller-deligne-lusztig-characters.pdf)：半単純元の中心化群の Green 関数から \(R_T^G(\theta)(su)\) を計算する定理。
