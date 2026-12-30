/++
文字列

文字列操作についてまとめます。

TODO: 置換(replace), 削除(remove), 分割(split)

Source: $(LINK_TO_SRC source/_string_example.d)
Macros:
    TITLE=文字列操作の例
+/
module string_example;

/++
D言語の文字列の種類

D言語の文字列は、基本的に文字の配列で、特別な型やクラスがあるわけではありません。ただし、文字型はchar(UTF-8), wchar(UTF-16), dchar(UTF-32)があり、それぞれ修飾子がありますので、種類は多いです。
また、UTF-8, UTF-16, UTF-32 以外の文字コードは「バイト列(符号なし8bit整数の配列)」という扱いです。ただし、一部のライブラリや、C言語との受け渡しインターフェースなどには便宜上char型を使うことがあります。

| 型修飾               | UTF-8                      | UTF-16                      | UTF-32                      | それ以外                    |
|:--------------------:|:--------------------------:|:---------------------------:|:---------------------------:|:---------------------------:|
| (none)               | char[]                     | wchar[]                     | dchar[]                     | ubyte[]                     |
| const型              | const(char)[]              | const(wchar)[]              | const(dchar)[]              | const(ubyte)[]              |
| inout型              | inout(char)[]              | inout(wchar)[]              | inout(dchar)[]              | inout(ubyte)[]              |
| shared型             | shared(char)[]             | shared(wchar)[]             | shared(dchar)[]             | shared(ubyte)[]             |
| const shared型       | const shared(char)[]       | const shared(wchar)[]       | const shared(dchar)[]       | const shared(ubyte)[]       |
| inout shared型       | inout shared(char)[]       | inout shared(wchar)[]       | inout shared(dchar)[]       | inout shared(ubyte)[]       |
| const inout型        | const inout(char)[]        | const inout(wchar)[]        | const inout(dchar)[]        | const inout(ubyte)[]        |
| const inout shared型 | const inout(shared char)[] | const inout shared(wchar)[] | const inout shared(dchar)[] | const inout shared(ubyte)[] |
| immutable型          | immutable(char)[]          | immutable(wchar)[]          | immutable(dchar)[]          | immutable(ubyte)[]          |

この中でも、特に利用頻度が高いのが`immutable(char)[]`型で、これは文字列リテラルの型であり、特別に`string`という別名が利用できます。
同様に、`immutable(wchar)[]`には`wstring`という別名が、`immutable(dchar)[]`には`dstring`という別名が、それぞれ利用できます。

immutableはマルチスレッド間でクリティカルセクションなしに同時アクセスできたり、寿命を考えなくてもよい点、const型への暗黙変換ができる点などが便利です。

以下のサンプルでは文字コード(UTF-8, UTF-16, UTF-32)のそれぞれの変換について説明します
+/
unittest
{
    import std.utf: toUTF8, toUTF16, toUTF32, toUTF16z;
    // 日本語のあいうえおはUTF-8で15バイト
    string str1 = "あいうえお";
    assert(str1.length == 15);

    // "あいうえお"を5要素で扱いたい場合は、dstringを使用する
    dstring str2 = "あいうえお"d;
    assert(str2.length == 5);

    // UTF-8からUTF-32への変換は toUTF32 でできます
    dstring str3 = str1.toUTF32();
    assert(str3 == str2);
    // 逆に、UTF-32からUTF-8は、toUTF8()
    assert(str2.toUTF8() == str1);

    // char型(UTF-8)の配列であるstr1でも、foreachで
    // dchar型(UTF-32)に変換して要素アクセスできます。
    size_t idx = 0;
    foreach (dchar c; str1)
    {
        assert(str2[idx] == c);
        idx++;
    }

    // UTF-16型へは toUTF16 を使います。
    wstring str4 = str1.toUTF16();
    wstring str5 = str2.toUTF16();

    // string型(immutable(char)[]型)をchar[]型にする場合は、
    // .dupでコピーを行います。
    char[] str6 = str1.dup;

    // char[]型をstring型(immutable(char)[]型)にする場合は、
    // .idupで破壊されないメモリとしてコピーします
    string str7 = str6.idup;
}

/++
文字列型の使い分け

文字列の型は、おおむね次のような使い分けをします。

- 普段使いは`string`
- 関数引数で、関数が終わった後はメモリが破壊されてもいいなら`const(char)[]`
- 関数引数で、関数が終わった後にメモリが破壊されて困るなら`string`
- 1文字が1要素であってほしい場合は`dchar[]`や`dstring`
- N文字目を書き換えたい場合は`dchar[]`
- Windows APIに渡すなら`wchar[]`や`const(wchar)[]`

さらに、D言語では、スライスの型はありません。`string`のスライスは`string`だし、`const(char)[]`のスライスは`const(char)[]`です。
+/
unittest
{
    // ■ 普段使いは string で大丈夫です
    string str1 = "あいうえお";

    // ■ 関数引数で、関数が終わった後はメモリが破壊されてもいいなら
    // `const(char)[]`を使います。
    // サンプルとして、文字列から「あい」を見つける関数
    // 「あい」をさがした後は死んでもかまわないので、
    // 引数は const(char)[] が妥当でしょう。
    bool findLove(const(char)[] str)
    {
        import std.string;
        return str.indexOf("あい") != -1;
    }
    // 関数を読んだ後でも引数が生き続けるケース
    assert(findLove(str1));
    // 関数を読んだ後に引数の寿命が終わり、メモリが破損するケース
    {
        char[15] str2 = "かきくけこ";
        assert(!findLove(str2[]));
    }

    // ■ 関数引数で、関数が終わった後にメモリが破壊されて困るなら`string`
    // 以下のメンバ関数のsetName, のように、関数が終わった後で
    // 寿命が尽きてはいけない場合には、stringや、コピーを保存する必要があります。
    struct Data
    {
        string name;
        void setName(string str)
        {
            name = str;
        }
        void setNameCopy(const(char)[] str)
        {
            // idupをつけるとconst(char)[]やchar[]のコピーを作り、
            // string型にしてくれます。
            name = str.idup;
        }
    }
    Data dat;
    // 関数を読んだ後でも引数が生き続けるケース
    dat.setName(str1);
    assert(dat.name == "あいうえお");
    // 関数を読んだ後に引数の寿命が終わり、メモリが破損するケース
    {
        char[15] str3 = "かきくけこ";
        dat.setNameCopy(str3[]);
    }
    // str3はすでに破棄されているが、コピーを取っているので
    // dat.nameにはアクセスできる
    assert(dat.name == "かきくけこ");

    // ■ 1文字が1要素であってほしい場合は`dchar[]`や`dstring`
    dstring str4 = "さしすせそ";
    // 以下のように文字数やN文字目の文字が欲しい場合、UTF-32を使います。
    assert(str4.length == 5);
    assert(str4[2] == 'す');

    // ■ N文字目を書き換えたい場合は`dchar[]`
    dchar[] str5 = "やかん"d.dup;
    str5[0] = 'ち';
    assert(str5 == "ちかん"d);

    // ■ Windows APIに渡すなら`wchar[]`や`const(wchar)[]`
    // 特にWindowsAPIに渡す場合はtoUTF16z()を呼び出して
    // "\0"終端の文字列の先頭ポインタを得ることができ、
    // そのままLPCWSTR等の型を要求する関数へ渡すことができます
    version (Windows)
    {
        import std.utf: toUTF16z;
        import core.sys.windows.windows: GetEnvironmentVariableW, NULL;
        GetEnvironmentVariableW(str1.toUTF16z(), NULL, 0);
    }
}


/++
文字列の連結➀

文字列は単純な文字の配列なので、`~`演算子で連結できます。
+/
unittest
{
    string str1 = "あいうえお";
    string str2 = "かきくけこ";
    // ~ で連結
    assert(str1 ~ str2 == "あいうえおかきくけこ");

    const(char)[] str3 = "さしすせそ";
    char[] str4 = "たちつてと".dup;

    // ~ による連結は、必ず新規でメモリを確保してコピーを作成するので、
    // char[]型にもstring型にもできます。
    char[] str5 = str1 ~ str3 ~ str4;
    assert(str5 == "あいうえおさしすせそたちつてと");

    // ただし、stringとchar[]型など、違う型修飾子が混じっている場合の
    // 連結後の型はchar[]型となるので、string型にするにはcastが必要です。
    string str6 = cast(immutable)(str1 ~ str3 ~ str4);
    assert(str6 == "あいうえおさしすせそたちつてと");

    // やってることはcast(immutable)と同じですが、assumeUniqueのほうが明示的です。
    // (ユニークと見なす＝ここ以外で参照していないメモリなので、immutableにして問題ないという意味)
    import std.exception: assumeUnique;
    string str7 = assumeUnique(str1 ~ str3 ~ str4);
    assert(str7 == "あいうえおさしすせそたちつてと");

    // 伸展しながら連結する場合、 ~= を使用します。
    // これは、str2 = str2 ~ str3 と同じ意味となります。
    str2 ~= str3;
    assert(str2 == "かきくけこさしすせそ");
    str2 ~= str4;
    assert(str2 == "かきくけこさしすせそたちつてと");
}


/++
文字列の連結➁

事前に長さの分からない文字列を構築する場合、`std.array` の `appender` を使います。

`appender` : https://dlang.org/phobos/std_array.html#appender
+/
unittest
{
    // 多くの文字を連結するときはappenderを使います

    import std.array : appender;

    auto buffer = appender!string;

    buffer.put("https://");
    buffer.put("github.com");
    buffer.put("/dlang");

    assert(buffer.data == "https://github.com/dlang");
}

/++
文字列の連結③

数値などの様々な値を文字列化したうえで連結した結果を得るには、`std.conv` の `text` 関数を利用します。

`text` : https://dlang.org/phobos/std_conv.html#text
+/
unittest
{
    import std.conv : text, wtext, dtext;

    // 引数に渡した内容をテキスト化して連結したものが得られます
    assert(text("out/", 10, ".json") == "out/10.json");

    // string, wstring, dstringの型に対し、対応する text, wtext, dtext関数があります
    string s1 = text("data/", 0, ".json");
    wstring s2 = wtext("data/", 1, ".json");
    dstring s3 = dtext("data/", 2, ".json");

    assert(s1 == "data/0.json");
    assert(s2 == "data/1.json"w);
    assert(s3 == "data/2.json"d);
}

/++
埋め込み文字列を使って変数や式の値を文字列にする例です。

二重引用符の前に `i` を付け、埋め込む式をドル記号に続く丸括弧で囲みます。
名前と個数を埋め込んで「Alice: 4 items」という文字列を作ります。個数には `count + 1` の計算結果を使います。

この記法で得られるのは、文字列の断片や式の値などからなる補間式シーケンス（Interpolation Expression Sequence、IES）です。
`string` を受け取る関数に渡すときは、`std.conv.text` で1つの文字列にまとめます。

仕様: https://dlang.org/spec/istring.html
+/
unittest
{
    import std.conv : text;

    string name = "Alice";
    int count = 3;

    string message = i"$(name): $(count + 1) items".text;
    assert(message == "Alice: 4 items");

    // text を通常の関数呼び出しで書いても同じです
    assert(text(i"$(name): $(count + 1) items") == message);
    assert(message == text(name, ": ", count + 1, " items"));

    // string を1つ受け取る関数に渡す場合
    string identity(string s) { return s; }
    static assert(!__traits(compiles, identity(i"$(name)")));
    assert(identity(i"$(name)".text) == name);
}

/++
埋め込み文字列で価格を小数点以下2桁にそろえる例です。

価格の 12.5 は 12.50 と表示し、個数の 3 は整数のまま表示します。
先に `text` で文字列にまとめると、どの数値が `double` だったか分からなくなります。

そこで、埋め込み文字列を `PriceLabel.display` に直接渡します。
`display` には、通常の `string` を受け取る関数と、補間式シーケンスを受け取る関数テンプレートを用意します。
後者では、`InterpolationHeader` と `InterpolationFooter` の間の引数を順に調べ、`double` の値だけに `format` を使います。
+/
unittest
{
    import core.interpolation : InterpolationHeader, InterpolationFooter;
    import std.array : appender;
    import std.conv : text;
    import std.format : format;

    // 同名の関数をオーバーロードできるように構造体にまとめます
    struct PriceLabel
    {
        static string display(string s) { return s; }

        static string display(Args...)(InterpolationHeader, Args args, InterpolationFooter)
        {
            auto buffer = appender!string;
            static foreach (i, T; Args)
            {
                static if (is(T == double))
                    buffer.put(format!"%.2f"(args[i]));
                else
                    // text は固定部分をそのまま、式の目印を空文字列にします
                    buffer.put(text(args[i]));
            }
            return buffer.data;
        }
    }

    double price = 12.5;
    int count = 3;
    assert(PriceLabel.display("price = 12.5") == "price = 12.5");
    assert(PriceLabel.display(i"price = $(price)".text) == "price = 12.5");
    assert(PriceLabel.display(i"price = $(price)") == "price = 12.50");
    assert(PriceLabel.display(i"price = $(price), count = $(count)")
           == "price = 12.50, count = 3");
}

/++
埋め込み文字列から式と計算結果の両方を取り出す例です。

式の表記「2 + 3」と計算結果の 5 を並べて、「2 + 3 = 5」という文字列を作ります。
ここではコンパイル時に計算できる式を1つだけ埋め込み、固定の文字列を含まないシーケンスをテンプレート引数に渡します。
`Parts[0].expression` が式を表す文字列、`Parts[1]` が計算結果です。
+/
unittest
{
    import core.interpolation : InterpolationHeader, InterpolationFooter;
    import std.conv : text;

    template explain(InterpolationHeader header, Parts...)
    {
        // 先頭の印を除くと、式の目印、式の値、末尾の印が残ります
        static assert(Parts.length == 3);
        static assert(Parts[2] == InterpolationFooter());
        enum explain = text(Parts[0].expression, " = ", Parts[1]);
    }

    static assert(explain!i"$(2 + 3)" == "2 + 3 = 5");
}

/++
書式化文字列

`std.format` の `format` を使います。

https://dlang.org/phobos/std_format.html#.format
+/
unittest
{
    import std.format : format;

    int n = 10;
    float f = 1.5;
    string url = "https://github.com";

    auto text = format!"%d, %f, %s"(n, f, url);

    assert(text == "10, 1.500000, https://github.com", text);
}

/++
完全一致、辞書順での比較
+/
unittest
{
    auto text = "ABC";
    assert(text == "ABC");
    assert(text < "abc");
}

/++
大文字小文字を無視して比較

`std.uni` の `icmp` を使います

`icmp` : https://dlang.org/phobos/std_uni.html#icmp
+/
unittest
{
    import std.uni;

    auto text = "ABC";
    assert(icmp(text, "abc") == 0);
    assert(icmp(text, "ab") == 1);
    assert(icmp(text, "abcd") == -1);

    // 使い方、戻り値のイメージ
    // "ABC" > "ab"
    // "ABC" - "ab" > 0
    assert(icmp(text, "abc") == 0);
    assert(icmp(text, "ab") > 0);
    assert(icmp(text, "abcd") < 0);
}

/++
「で始まる」「で終わる」の例

`std.algorithm` の `startsWith`, `endsWith` を使います。

`startsWith` : $(LINK https://dlang.org/phobos/std_algorithm_searching.html#.startsWith)$(BR)
`endsWith` : $(LINK https://dlang.org/phobos/std_algorithm_searching.html#.endsWith)
+/
unittest
{
    import std.algorithm : startsWith, endsWith;

    auto text = "std.algorithm";

    // ～で始まる
    assert(startsWith(text, "std."));
    assert(text.startsWith("std."));

    // ～で終わる
    assert(endsWith(text, ".algorithm"));
    assert(text.endsWith(".algorithm"));
}

/++
文字列が出現する位置を検索します。

`std.string` の `indexOf` を使用します。

`indexOf` : https://dlang.org/phobos/std_string.html#.indexOf
+/
unittest
{
    import std.string : indexOf;

    auto text = "std.algorithm.searching";

    assert(indexOf(text, "search") == 14);
    assert(text.indexOf("search") == 14);

    // 大文字小文字を無視することもできます
    // std.typeconsからYesやNoをimportして使います
    import std.typecons : Yes, No;
    import std.string : CaseSensitive;

    auto url = "https://github.com/dlang/dmd";
    assert(url.indexOf("GITHUB", No.CaseSensitive));
}

/++
文字列の置換

`std.array` の `replace` あるいは `replaceFirst`, `replaceLast`, `replaceInPlace`, `replaceInto` を使用します。
ただし、 `replace`, `replaceInPlace` に関しては `std.string` の中にもaliasがあるため、どちらからimportしてもよいです。

それぞれの違いは以下。

| 置換関数 | 特徴 |
|:--------:|:-----|
| replace        | 第1引数の文字列(配列)の中の、第2引数に完全一致する **すべての** 部分を、第3引数の文字列(配列)で置き換えた新しい文字列を返します。 |
| replaceFirst   | 第1引数の文字列(配列)の中の、第2引数に完全一致する **最初の** 部分を、第3引数の文字列(配列)で置き換えた新しい文字列を返します。 |
| replaceLast    | 第1引数の文字列(配列)の中の、第2引数に完全一致する **最後の** 部分を、第3引数の文字列(配列)で置き換えた新しい文字列を返します。 |
| replaceInto    | 第2引数の文字列(配列)の中の、第3引数に完全一致する **すべての** 部分を、第4引数の文字列(配列)で置き換えて **第1引数のOutputRangeにput** します。 |
| replaceInPlace | 第1引数の文字列(配列)の中の、**第2引数～第3引数** までの部分を、第4引数の文字列(配列)で **上書きで置き換えて** 返します。 |

`replace`, `replaceFirst`, `replaceLast` は元の文字列はそのままに、新しい文字列を作成します。これにはメモリ割り当てが発生します。

`replaceInto` は、元の文字列はそのままに、新しい文字列を作成するというのは `replace` と同じですが、新しくできた文字列をOutputRangeの中に入れてくれるので、この関数の中で新しいメモリ割り当ては行われません。例えば数百MBある文字列を置換してファイルに書き出したい、とかのユースケースで役に立ちます。

`replaceInPlace` は、元の文字列を上書きします。また、文字列の一致箇所という置換方法はできないため、第2引数と第3引数には `indexOf()` と文字列長を組み合わせて、添え字の範囲を指定する必要があります。$(BR)
単に `text.replaceInPlace(text.indexOf(a), text.indexOf(a) + a.length, b)` は、 `text = text.replace(a, b)` と同じです。ただし、特殊な状況下(`dchar[]`を`dchar[]`で置換し、より短い文字列になる場合)では、メモリ割り当てが発生しません。
+/
unittest
{
    import std.string: replace;
    auto text = "いっぱい";
    assert(text.replace("い", "お") == "おっぱお", "何考えてるのよ、変態！");
    assert(text == "いっぱい");

    import std.array: replaceFirst, replaceLast;
    auto text2 = "abracadabra";
    assert(text2.replaceFirst("abra", "アブラ") == "アブラcadabra");
    assert(text2 == "abracadabra");
    assert(text2.replaceLast("abra", "aブラ") == "abracadaブラ");

    import std.array: replaceInto, appender;
    auto text3 = "std.algorithm.mutation";
    auto text3out = appender!string;
    text3out.replaceInto(text3, "mut", "iter");
    assert(text3out.data == "std.algorithm.iteration");

    import std.array: replaceInPlace;
    import std.string: indexOf;
    string text4 = "std.algorithm.iteration";
    // text4.replaceInPlace("iter", "mut") と書きたいところだが、できない。
    text4.replaceInPlace(text4.indexOf("iter"), text4.indexOf("iter") + "iter".length, "mut");
    assert(text4 == "std.algorithm.mutation");
}

/++
文字列の置換(正規表現)

`std.regex` の `replaceAll`, `replaceFirst` を使用します。
ちなみに、以下のサンプルでは紹介しませんが、 `replace` に対する `replaceInto` と同様にOutputRange用の `replaceAllInto`, `replaceFirstInto` もあります。
+/
unittest
{
    import std.regex: regex, replaceAll, replaceFirst;
    auto text = "abracadabra";
    // 正規表現でサブマッチ部分を置換後に使用するケース
    assert(text.replaceAll(regex("(.a)"), "[$1]") == "ab[ra][ca][da]b[ra]");
    // 肯定後読みとサブマッチ部分を置換後に使用するケース
    assert(text.replaceFirst(regex("(?<=d)(.)bra"), "$1ブラ") == "abracadaブラ");
}

/++
プログラムの整形文字列表現

chompPrefixやstrip、outdent、などを使うことで、プログラム言語などの文字列表現をいい感じに記載することができます。

ポイントはoutdentでインデントを解除することで、その前後にoutdentの入力にマッチするようにいい感じにchompPrefixで先頭の改行を削除したり、outdent結果を欲しい形に合うようにstripで先頭・末尾の改行を含む空白文字を削除するなどの前処理・後処理をします。

パーサーを扱うようなプログラムなどで活躍します。

`outdent`: https://dlang.org/phobos/std_string.html#.outdent$(BR)
`chompPrefix`: https://dlang.org/phobos/std_string.html#.chompPrefix$(BR)
`strip`: https://dlang.org/phobos/std_string.html#.strip
+/
unittest
{
    import std.json;
    import std.string: outdent, chompPrefix, strip;
    auto jv = JSONValue(
        [
            "one": JSONValue(1),
            "two": JSONValue(
            [
                JSONValue(2),
                JSONValue("弐")
            ])
        ]);

    // jvを文字列化したものが正しいことをassertすると
    // 入れ子になっていると以下のようになってしまい、1行だと見づらいですね。
    assert(jv.toString() == `{"one":1,"two":[2,"弐"]}`);

    // まして、整形したものｎあぁああああああああああ！！！！！
    assert(jv.toPrettyString() == "{\n    \"one\": 1,\n    \"two\": [\n        2,\n        \"弐\"\n    ]\n}");

    // しかしながら、改行してしまうと以下のようにインデントが崩れてしまいます。
    assert(jv.toPrettyString() == `{
    "one": 1,
    "two": [
        2,
        "弐"
    ]
}`);

    // これを解決するためには、以下のようにchompPrefix, outdentを使います。
    assert(jv.toPrettyString() == `
    {
        "one": 1,
        "two": [
            2,
            "弐"
        ]
    }`.chompPrefix("\n").outdent);

    string fixLines(string s)
    {
        version (Windows)
        {
            import std.array: replace;
            return s.replace("\r\n", "\n");
        }
        else return s;
    }

    // 最初にoutdent、次にstripでもOK。(この場合最後の改行もなくなる)
    // ついでに以下の例は q{ ... } の文字列表現です。
    // また、fixLinesを通すのは、q{ ... }が改行コードをそのまま拾ってしまうため
    // gitの設定如何でCRLFだったりLFだったりする場合があるのを均すためです。
    assert(jv.toPrettyString() == fixLines(q{
        {
            "one": 1,
            "two": [
                2,
                "弐"
            ]
        }
    }.outdent.strip));
}

/++
16進数文字列の変換

バイト列を16進数の文字列で表現したものをバイト列に変換するのと、その逆を行います。

See_Also:
    - https://dlang.org/phobos/std_conv.html#hexString
    - https://dlang.org/phobos/std_conv.html#to
    - https://dlang.org/phobos/std_range.html#chunks
    - https://dlang.org/phobos/std_algorithm_iteration.html#.map
    - https://dlang.org/phobos/std_array.html#.array
    - https://dlang.org/phobos/std_format.html#.format
    - https://dlang.org/phobos/std_digest.html#.toHexString

$(WORKAROUND_ISSUE22230)
+/
@safe unittest
{
    // コンパイル時に、バイト列を16進数の文字列で表現したものをバイト列に変換
    import std.conv: hexString;
    static immutable bindat = hexString!"010203a4b5c6";
    static assert(bindat == [0x01, 0x02, 0x03, 0xa4, 0xb5, 0xc6]);

    // 実行時に、バイト列を16進数の文字列で表現したものをバイト列に変換
    import std.conv: to;
    import std.range: chunks;
    import std.algorithm: map;
    import std.array: array;
    auto hexstr = "010203a4b5c6";
    auto rtbindat = hexstr.chunks(2).map!(a => a.to!ubyte(16)).array;
    assert(rtbindat == [0x01, 0x02, 0x03, 0xa4, 0xb5, 0xc6]);
    // コンパイル時でも行ける
    static immutable ctbindat = "010203a4b5c6".chunks(2).map!(a => a.to!ubyte(16)).array;
    static assert(ctbindat == [0x01, 0x02, 0x03, 0xa4, 0xb5, 0xc6]);

    // 実行時に、バイト列を16進数の文字列で表現したものに変換
    import std.format: format;
    auto rthexstr = format!"%(%02x%)"(rtbindat);
    assert(rthexstr == "010203a4b5c6");
    // コンパイル時でも行ける
    static immutable cthexstr = format!"%(%02x%)"(ctbindat);
    static assert(cthexstr == "010203a4b5c6");

    // 本当はダイジェスト値用ですが、これでも大丈夫です。
    // formatより若干速いはず。
    // ただし、コンパイル時には使えません。
    import std.digest: toHexString, LetterCase;
    assert(rtbindat.toHexString() == "010203A4B5C6");
    assert(rtbindat.toHexString!(LetterCase.lower) == "010203a4b5c6");
}
