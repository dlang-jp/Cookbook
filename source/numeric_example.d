/++
数値計算

標準ライブラリで提供される数値計算の関数などについてまとめます。

主に `std.math` や `std.mathspecial`、 `std.numeric` を使った例を対象とします。

Source: $(LINK_TO_SRC source/_numeric_example.d)
Macros:
    TITLE=数値計算でよく利用される関数などの使用例
+/
module numeric_example;

/++
浮動小数点数の同値判定の例です。

浮動小数点数は計算の過程で誤差が出るため、相対誤差や絶対誤差を考慮して比較します。

`std.math` の `isClose` を利用します。

std.math.isClose : $(LINK https://dlang.org/phobos/std_math.html#.isClose)$(BR)
+/
unittest
{
    import std.math : isClose;

    // float の場合と double の場合で異なる相対誤差が用いられます
    assert(isClose(1.0f, 0.999_99f));
    assert(!isClose(1.0, 0.999_99));
    assert(isClose(1.0, 0.999_999_999));

    // isClose は、第3引数で相対誤差、第4引数で絶対誤差をそれぞれ指定します。
    // 相対誤差は型によって異なり、絶対誤差の既定値は 0.0 です。
    assert(isClose(1.0, 1.1, 0.1)); // 相対誤差10%まで許容し、絶対誤差は考慮しない
}

/++
内積を計算する例です。

`std.numeric` の `dotProduct` を利用します。
+/
unittest
{
    import std.numeric : dotProduct;

    auto a = [1.0, 2.0, 3.0];
    auto b = [-1.0, 2.0, -3.0];

    auto s = dotProduct(a, b);
    assert(s == -6.0);
}

/++
コサイン類似度を計算する例です。

要素数の等しい2つの浮動小数点数のレンジをベクトルとみなし、向きの近さを調べます。
どちらもゼロベクトルでなければ、数学上の値は−1から1までです。
同じ向きなら1、直交すれば0、反対向きなら−1です。
ここで `[0, 1]` と `[0, 0]` をそれぞれ `[1, 0]` と比べてみます。
`std.numeric.cosineSimilarity` の戻り値はどちらも0です。
`[0, 0]` は要素が2個あっても、向きを定められません。
少なくとも、直交と解釈する前にゼロベクトルでないことを確かめます。
極端に大きい値や小さい値では浮動小数点演算のオーバーフローやアンダーフローにも注意が必要です。
+/
unittest
{
    import std.math : isClose;
    import std.numeric : cosineSimilarity;

    auto a = [3.0, 2.0, 1.0, 1.0];
    auto b = [2.0, 2.0, 1.0, 0.0];

    auto s = cosineSimilarity(a, b);
    assert(s.isClose(0.9467292624062573));

    auto x = [1.0, 0.0];
    assert(cosineSimilarity(x, [1.0, 0.0]) == 1.0);
    assert(cosineSimilarity(x, [0.0, 1.0]) == 0.0);
    assert(cosineSimilarity(x, [-1.0, 0.0]) == -1.0);
    assert(cosineSimilarity(x, [0.0, 0.0]) == 0.0);
}

/++
標準正規分布の累積分布関数とその逆関数を計算する例です。

それぞれ `std.mathspecial` モジュールの `normalDistribution` と `normalDistributionInverse` という関数で提供されます。

正規分布 : $(LINK https://ja.wikipedia.org/wiki/%E6%AD%A3%E8%A6%8F%E5%88%86%E5%B8%83)

累積分布関数 : $(LINK https://ja.wikipedia.org/wiki/%E7%B4%AF%E7%A9%8D%E5%88%86%E5%B8%83%E9%96%A2%E6%95%B0)
+/
unittest
{
    import std.math : isClose;
    import std.mathspecial : normalDistribution, normalDistributionInverse;

    // 引数は real 型で提供されます。
    real x = 0.5;

    // 標準正規分布であり、平均は0、分散は1となります。
    // 累積分布関数なので、戻り値は確率であり [0, 1] となります。
    auto p = normalDistribution(x);
    assert(p.isClose(0.691462461));

    // 累積分布の逆関数を計算します。引数に確率を指定し、対応する値を得ます。
    auto x_inv = normalDistributionInverse(p);
    assert(x_inv.isClose(x));
}

/++
高速フーリエ変換で波形の繰り返し周期を調べる例です。

1秒ごとに測った値 4, 3, 2, 3, 4, 3, 2, 3 から、周波数 0.25 Hz、周期4秒を求めます。

`std.numeric.fft` は Cooley–Tukey 法を用いて、等間隔で測った値を周波数ごとの係数に変換します。
実数を入力しても複素数が返ります。出力型の既定値は `double` なので、この例の戻り値は `std.complex.Complex!double[]` です。
ここでは点数を2以上の2の累乗とし、測定間隔を正の値とします。

0 Hz の直流成分（平均値に対応）は除きます。実数入力では正負の周波数の係数の絶対値が等しいので、
添字1から点数の半分までを調べ、絶対値が最大の係数を選びます。
周波数は添字を「点数 × 測定間隔」で割った値、周期は周波数の逆数です。

直流以外の係数がすべて0なら0 Hzを返し、周期は計算しません。実測値ではノイズや丸め誤差への対処が必要です。
複数の振動を含む場合、選んだ成分の周期が波形全体の周期と一致するとは限りません。係数の絶対値と振幅の大小関係も異なることがあります。

std.numeric.fft : $(LINK https://dlang.org/library/std/numeric/fft.html)
+/
unittest
{
    import std.complex : Complex, sqAbs;
    import std.math : isClose;
    import std.numeric : fft;

    double peakFrequency(Complex!double[] spectrum, double interval)
    {
        size_t index = 0;
        double largest = 0.0;
        foreach (k; 1 .. spectrum.length / 2 + 1)
        {
            // 絶対値の二乗を比べれば、平方根を求めずに済みます。
            auto value = sqAbs(spectrum[k]);
            if (value > largest)
            {
                largest = value;
                index = k;
            }
        }
        return index / (spectrum.length * interval);
    }

    double[] samples = [4, 3, 2, 3, 4, 3, 2, 3];
    Complex!double[] bins = fft(samples);

    auto frequency = peakFrequency(bins, 1.0);
    assert(frequency.isClose(0.25));
    if (frequency > 0.0)
        assert((1.0 / frequency).isClose(4.0));

    // 同じ値を0.5秒間隔で測った場合
    assert(peakFrequency(bins, 0.5).isClose(0.5));

    // 一定値なら振動なし、交互の値なら0.5 Hz
    assert(peakFrequency(fft([3.0, 3, 3, 3]), 1.0) == 0.0);
    assert(peakFrequency(fft([4.0, 2, 4, 2]), 1.0).isClose(0.5));

    // 波形全体は4秒周期ですが、選ばれる成分は2秒周期です。
    assert(peakFrequency(fft([10.0, 3, 4, 3, 10, 3, 4, 3]), 1.0).isClose(0.5));
}
