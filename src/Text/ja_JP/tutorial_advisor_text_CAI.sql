-- Accessibility-specific instructions for active Firaxis tutorial advisor
-- messages and callout bodies. Gameplay explanations remain vanilla unless
-- their presentation depends on visual or pointer-based information.

-- Unit selection, movement, combat, and actions.
UPDATE LocalizedText SET Text = 'カンマまたはピリオドを押して、行動可能なユニットを開拓者が選択されるまで切り替えてください。' WHERE Tag = 'LOC_META_1_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '開拓者を選択した状態で Tab を押し、ユニット行動リストを開きます。上矢印と下矢印で移動するか、都市を建設の一部を入力して見つけ、Enter を押してください。Alt プラス B を押すこともできます。' WHERE Tag = 'LOC_META_2_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'カンマまたはピリオドを押して、行動可能なユニットを戦士が選択されるまで切り替えてください。' WHERE Tag = 'LOC_META_9_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '軍事ユニットは敵ユニットのタイルに移動することで攻撃します。戦士を選択した状態で Alt プラス M を押し、ナビゲーションカーソルを蛮族の戦士へ移動してください。Space を押すと、攻撃を確定せずに戦闘予測を聞けます。対戦相手と評価、双方の予測ダメージ、戦闘力、修正値などが読み上げられます。Enter を1回押すと攻撃準備に入り、戦闘予測に続いてもう一度押して戦闘を確定と読み上げられます。もう一度 Enter を押すと攻撃します。' WHERE Tag = 'LOC_META_10_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '戦士の [ICON_Movement] 移動力は 2 です。戦士を選択した状態で Shift プラス 2 を押すと残り移動力を聞けます。1タイルだけの即時移動は、Alt プラス Q または Alt プラス テンキー7 で北西、Alt プラス E または Alt プラス テンキー9 で北東、Alt プラス A または Alt プラス テンキー4 で西、Alt プラス D または Alt プラス テンキー6 で東、Alt プラス Z または Alt プラス テンキー1 で南西、Alt プラス C または Alt プラス テンキー3 で南東へ移動します。指定した目的地や遠方へ移動するには、Alt プラス M を押し、ナビゲーションカーソルを動かして Space で目的地情報を聞き、Enter を押してください。' WHERE Tag = 'LOC_META_16_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '草原や平原などの開けた地形では [ICON_Movement] 移動力を 1 消費し、森や丘陵など移動しにくい地形では 2 以上消費します。ナビゲーションカーソルをタイルに合わせて X を押すと、移動コストなどの地形情報を聞けます。' WHERE Tag = 'LOC_META_17_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Alt プラス M を押し、ナビゲーションカーソルを指定された目的地へ動かして Enter を押し、戦士を移動させてください。ワールドスキャナーを使うと、すべてのタイルを確認せずに既知のマップオブジェクトを探せます。チュートリアルの目標マーカーが出ている場合、そのタイルはチュートリアルカテゴリに表示されます。カテゴリ移動は Ctrl プラス Page Up と Page Down、サブカテゴリは Shift プラス Page Up と Page Down、グループは Page Up と Page Down、項目は Alt プラス Page Up と Page Down です。End を押すと現在の結果への方角と距離を聞け、Home を押すとナビゲーションカーソルをそこへ移動します。' WHERE Tag = 'LOC_META_17b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '原住民の集落を探索するには、ユニットをそのタイルへ移動させます。戦士を選択した状態で、クイック移動または移動モードを使って原住民の集落のタイルに入ってください。' WHERE Tag = 'LOC_META_20_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '斥候の [ICON_Movement] 移動力は 3 あり、他の多くのユニットより遠くへ進めます。斥候を選択した状態で Shift プラス 2 を押して残り移動力を確認し、クイック移動または移動モードで未探索の土地へ向かって探索してください。' WHERE Tag = 'LOC_META_21_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '労働者を選択した状態で、クイック移動または移動モードを使い、都市の隣にある指定の平原タイルへ移動してください。' WHERE Tag = 'LOC_META_23_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'このタイルで労働者を選択した状態で Tab を押し、施設サブメニューを開いてください。新しいリストが開くので、上矢印と下矢印で移動するか、農場の一部を入力して施設を建設: 農場を見つけ、Enter を押してください。' WHERE Tag = 'LOC_META_24_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '労働者は労働力が尽きるまで最大3回、施設を建設できます。この労働者は1回使用しており、残り回数は 2 です。労働者を選択した状態で Shift プラス 4 を押すと、いつでも残り使用回数を聞けます。' WHERE Tag = 'LOC_META_26_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'ユニットには複数ターンにわたる移動命令を出せるため、毎ターン個別に指示する必要がありません。ユニットを選択して Alt プラス M を押し、ナビゲーションカーソルを最終目的地へ動かして Enter を押してください。' WHERE Tag = 'LOC_META_28a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Ctrl プラス S を押してナビゲーションカーソルを現在の首都へ移動するか、スキャナーの都市カテゴリから見つけてください。その後 Alt プラス M を押し、必要ならカーソルを首都へ戻して Enter を押し、戦士に首都への帰還を指示してください。' WHERE Tag = 'LOC_META_28_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'この石材はボーナス資源です。都市に [ICON_Production] 生産力 +1 を追加します。ここに採石場を建設すると、ボーナスは [ICON_Production] 生産力 +2 に増えます。ナビゲーションカーソルをタイルに合わせて W を押すと、資源、産出物、労働状態、真水、所有状況の情報を聞けます。' WHERE Tag = 'LOC_META_31a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'クイック移動で労働者を北東の石材資源タイルへ1タイル移動させてください。移動したら Tab を押して施設サブメニューを開き、施設を建設: 採石場を見つけて Enter を押します。' WHERE Tag = 'LOC_META_31b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'クイック移動または複数ターン移動の命令を使って、斥候で探索を続けてください。' WHERE Tag = 'LOC_META_35_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '戦士を選択した状態で Alt プラス F を押してください。Tab を押してユニット行動リストから守りを固めるを選び、Enter を押すこともできます。' WHERE Tag = 'LOC_META_36_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '軍事ユニットを進軍させないときは、守りを固めるのが有効です。最大2ターン守りを固めると、攻撃された際の [ICON_Strength] 戦闘力が上昇します。守りを固めるはユニット行動リストから実行でき、ショートカットは Alt プラス F です。' WHERE Tag = 'LOC_META_36a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '労働者にはまだ残り使用回数が1回あります。選択した状態で Shift プラス 4 を押すと残り回数を聞けます。[ICON_Production] 生産力を得るために丘陵に鉱山を建設するか、[ICON_Food] 食料を得るために平原に農場を建設できます。移動と建設は別のターンになる場合があります。' WHERE Tag = 'LOC_META_38a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '開拓者と戦士を一緒に移動させる簡単な方法は、護衛陣形に編成することです。隊形コマンドはユニット行動リストにあります。' WHERE Tag = 'LOC_META_43a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '開拓者または戦士のいずれかを選択し、Tab を押してもう一方のユニットとの護衛陣形を組むを見つけて Enter を押してください。' WHERE Tag = 'LOC_META_43_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'この目的地は数タイル先にあります。隊形を選択して Alt プラス M を押し、ナビゲーションカーソルを南東の指定された目的地へ動かして Enter を押し、移動命令を出してください。道中の自由な探索には斥候を使えます。' WHERE Tag = 'LOC_META_44_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '開拓者が都市を建てられる状態になったら、ユニット行動リストの都市を建設を使うか、Alt プラス B を押してください。残り [ICON_Movement] 移動力がない場合は、先にターンを終了してください。' WHERE Tag = 'LOC_META_57_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '各 [ICON_GreatPerson] 偉人は、指定されたマップ上の場所で1つ以上の特別なボーナスを発動できます。偉人が適切な場所にいたら、ユニット行動リストの偉人を発動を使ってください。ボーナスをすべて使い切ると偉人は消費されます。' WHERE Tag = 'LOC_META_138_BODY' AND Language = 'ja_JP';

-- Map exploration, plots, cities, and spoken information.
UPDATE LocalizedText SET Text = 'ゲーム開始時点では、自分の都市とその周囲の地形だけが見えており、世界の残りは未探索です。Q、E、A、D、Z、C キーまたは対応するテンキーでナビゲーションカーソルを動かしてください。カーソルの音声は未探索タイルも判別して読み上げます。' WHERE Tag = 'LOC_META_14_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '戦士は [ICON_Movement] 移動力をすべて使い切り、このターンの行動を終えました。選択した状態で Shift プラス 2 を押すと残り移動力がないことを聞けます。生産と研究は進行中のため、他に判断すべきことはありません。' WHERE Tag = 'LOC_META_19_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '資源には高級資源、戦略資源、ボーナス資源の3種類があります。高級資源は [ICON_Amenities] 快適性をもたらし、戦略資源は強力なユニットの生産に必要となり、ボーナス資源は産出物を増やします。スキャナーの資源カテゴリでは、これらの分類や資源名ごとに既知の資源を探せます。ナビゲーションカーソルをタイルに合わせて W を押すと、資源と産出物を聞けます。' WHERE Tag = 'LOC_META_30_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '都市の場所を選ぶ際は、周囲の [ICON_Food] 食料、資源、真水を考慮してください。スキャナーのおすすめカテゴリには都市建設に適した場所が並びますが、現在のようにチュートリアル側で目的地があらかじめ選ばれていることもあります。周辺の土地でナビゲーションカーソルを動かし、W を押して産出物、資源、労働状態、真水、所有状況を確認してください。' WHERE Tag = 'LOC_META_56_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '都市の規模は [ICON_Citizen] 人口で表されます。都市を選択してチルダを押すと概要を聞けます。' WHERE Tag = 'LOC_META_103_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '各都市は周辺の土地を自国専用の領土として獲得します。近くのタイルへナビゲーションカーソルを動かして W を押し、産出物や真水とともに所有状況を聞いてください。国境内の地形特性や資源は都市に大きな影響を与えます。' WHERE Tag = 'LOC_META_104_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '各都市は毎ターンの開始時に、市民を配置して働かせているタイルから産出物を得ます。都市を選択して Shift プラス 7 を押すと合計産出物を聞けます。個別のタイルにナビゲーションカーソルを合わせて W を押すと、そのタイルの産出物と市民の配置状況を聞けます。' WHERE Tag = 'LOC_META_106_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '都市の国境内にある各タイルは産出物を生み出せます。[ICON_Food] 食料は都市の成長を促し、[ICON_Production] 生産力はユニット、建造物、区域、遺産の建設に使われます。都市を選択して Shift プラス 3 を押すと成長状況、Shift プラス 7 を押すと合計産出物を聞けます。' WHERE Tag = 'LOC_META_107_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'タイルから産出物を得るには、[ICON_Citizen] 市民を1人配置して働かせる必要があり、市民1人につき1タイルを耕作できます。ナビゲーションカーソルをタイルに合わせて W を押すと、そのタイルで市民が働いているかどうかを聞けます。' WHERE Tag = 'LOC_META_108_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '区域の配置が始まると、スキャナーの有効なターゲットカテゴリに配置可能なタイルが一覧表示されます。ナビゲーションカーソルを移動させ、Space を押すと現在のタイルの配置情報と隣接ボーナスの詳細を聞けます。' WHERE Tag = 'LOC_META_81_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'このタイルは二辺が山岳に接しているため、ここにキャンパスを建てると毎ターン [ICON_Science] 科学力 +2 を得られます。配置モード中にナビゲーションカーソルの位置で Space を押すと、現在のタイルの配置情報と隣接ボーナスを聞けます。' WHERE Tag = 'LOC_META_82_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'ナビゲーションカーソルを選択されたタイルへ移動し、Space を押してキャンパスの配置情報を確認してから、Enter を押してキャンパスの建設を開始してください。' WHERE Tag = 'LOC_META_83_BODY' AND Language = 'ja_JP';

-- Production and turn progression.
UPDATE LocalizedText SET Text = '都市を選択した状態で Tab を押して都市行動リストを開き、生産の変更を見つけて Enter を押してください。Alt プラス バックスラッシュを押すこともできます。' WHERE Tag = 'LOC_META_3_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '生産選択画面はユニット、建造物、区域、遺産のツリーで構成されています。上矢印と下矢印で表示中の項目を移動し、左矢印と右矢印でカテゴリを折りたたんだり展開したりできます。項目名の一部を入力して検索することもできます。生産したい項目で Enter を押してください。' WHERE Tag = 'LOC_META_4a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Ctrl プラス Space を押してターンを終了してください。' WHERE Tag = 'LOC_META_5_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Ctrl プラス Space を押して次のターンへ進んでください。' WHERE Tag = 'LOC_META_13_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'もう一度 Ctrl プラス Space を押して次のターンへ進んでください。' WHERE Tag = 'LOC_META_19b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '都市ではユニットの訓練だけでなく、モニュメントなどの建造物も建設できます。生産ツリーからモニュメントを見つけて Enter を押してください。' WHERE Tag = 'LOC_META_27_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '斥候での探索を続けてください。労働者と斥候への命令が終わったら、Ctrl プラス Space を押してターンを終了します。' WHERE Tag = 'LOC_META_39_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '都市行動リストの生産の変更から、または Alt プラス バックスラッシュで生産選択画面を開いてください。' WHERE Tag = 'LOC_META_41b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '生産ツリーで開拓者を見つけて Enter を押し、生産を開始してください。' WHERE Tag = 'LOC_META_41_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '生産ツリーで投石兵を見つけて Enter を押してください。生産を選んだら Ctrl プラス Space を押してターンを終了します。' WHERE Tag = 'LOC_META_45_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '項目の生産には時間がかかります。生産選択画面の各項目では、コストと完了までのターン数が読み上げられます。この見積もりは項目の [ICON_Production] 生産コストと都市の毎ターンの [ICON_Production] 生産力を比較したものです。都市を選択した状態で Shift プラス 2 を押すと、現在の生産物と残りターン数を聞けます。' WHERE Tag = 'LOC_META_5b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '生産ツリーでキャンパスを見つけて Enter を押し、この都市での建設を開始してください。' WHERE Tag = 'LOC_META_80_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '選択中の都市から Alt プラス バックスラッシュまたは都市行動リストで生産の変更を開いてください。生産ツリーで図書館を見つけて Enter を押します。' WHERE Tag = 'LOC_META_87_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '進行中の生産を中断して戦闘ユニットを訓練するには、生産の変更を開いて生産ツリーからそのユニットを選んでください。前の項目で蓄積された進捗は保持されます。' WHERE Tag = 'LOC_META_90_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '生産ツリーで労働者を見つけて Enter を押し、生産を開始してください。' WHERE Tag = 'LOC_META_102_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'ここから先はこの都市で何を生産するかを自分で決めます。生産ツリーには、タイル改善のための労働者、軍事用の戦闘ユニット、[ICON_Food] 食料と [ICON_Housing] 住宅を増やす穀物庫など有用な選択肢があります。' WHERE Tag = 'LOC_META_110_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'ターン終了を妨げているタスクは Shift プラス Space で聞けます。Ctrl プラス Shift プラス Space を押すとターンブロッカー一覧全体が開きます。この都市の生産が完了したため、次に生産するものを選ぶ必要があります。' WHERE Tag = 'LOC_META_11a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '現在ターンを止めている項目は生産を選択だけなので、Ctrl プラス Space を押すと直接その画面が開きます。Ctrl プラス Shift プラス Space でターンブロッカー一覧を開き、生産を選択を見つけて Enter を押すこともできます。' WHERE Tag = 'LOC_META_11_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '都市の生産キューに労働者が追加されました。完了には数ターンかかります。他に決めることはないため、Ctrl プラス Space を押してターンを終了してください。' WHERE Tag = 'LOC_META_13a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '陶磁器の研究が始まりました。斥候を動かしたら、Ctrl プラス Space を押してターンを終了してください。' WHERE Tag = 'LOC_META_117_BODY' AND Language = 'ja_JP';

-- Research, civics, government, and other screens.
UPDATE LocalizedText SET Text = '研究を選択が現在のターンアクションになっている状態で Ctrl プラス Space を押すと、研究選択画面が開きます。Ctrl プラス Shift プラス Space でターンブロッカー一覧を開き、上矢印と下矢印で移動するか研究を選択の一部を入力して見つけ、Enter を押すこともできます。' WHERE Tag = 'LOC_META_6_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '研究選択画面は利用可能な研究ツリーから開きます。上矢印と下矢印で移動するか、採鉱の一部を入力して見つけ、Enter を押して研究を開始してください。' WHERE Tag = 'LOC_META_7_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '利用可能な研究ツリーで陶磁器を見つけて Enter を押してください。' WHERE Tag = 'LOC_META_33_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '文明は常に何か1つの技術を研究していなければなりません。採鉱が完了したため、ターンを終了する前に次の技術を選ぶ必要があります。' WHERE Tag = 'LOC_META_116_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '研究を選択が現在のターンアクションになっている状態で Ctrl プラス Space を押すと、研究選択画面が開きます。' WHERE Tag = 'LOC_META_332_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '利用可能な研究ツリーで灌漑を見つけて Enter を押してください。' WHERE Tag = 'LOC_META_SELECT_IRRIGATION' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '筆記が完了したため、利用可能な研究ツリーから別の技術を選んでください。畜産と青銅器はどちらも役立つ選択肢です。' WHERE Tag = 'LOC_META_84_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '技術の発見は前提技術を通じてさらなる技術へとつながります。技術ツリーでは、社会制度で紹介されたものと同じグリッド表示、ツリー表示、グラフ表示を使って、それらの経路と各技術が解放する要素を確認できます。' WHERE Tag = 'LOC_META_46_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Shift プラス Tab を押してローンチバーを開き、技術ツリーを選んでください。Ctrl プラス Shift プラス R を押すこともできます。' WHERE Tag = 'LOC_META_46a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '技術ツリーは最初はグリッド表示で開き、その後は最後に選んだ表示を記憶します。グリッド表示では時代が列になり、各時代の中で研究ティアが左から右に並びます。社会制度ツリーで導入された矢印キー移動や文字入力検索と同じ操作が使えます。表示ドロップダウンにはグリッド、グラフ、ツリーがあります。Alt プラス 1 でグリッド、Alt プラス 2 でグラフ、Alt プラス 3 でツリーを選択します。グラフ表示では、右矢印でフォーカス中の技術が解放する技術へ進み、左矢印で前提技術へ戻り、上矢印または下矢印で同じ接続元の別候補へ切り替わります。詳細読み上げ機能を使うと、フォーカス中の項目の詳細情報をセクションごとに聞けます。Alt プラス 上矢印と Alt プラス 下矢印で前後のセクションへ移動して読み上げ、Alt プラス Home と Alt プラス End で最初と最後のセクションへジャンプして読み上げます。' WHERE Tag = 'LOC_META_47_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '完了した技術は技術ツリーで完了済みとして読み上げられます。陶磁器は完了済みになりました。' WHERE Tag = 'LOC_META_48_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '現在研究できる技術は技術ツリーで利用可能として読み上げられます。' WHERE Tag = 'LOC_META_49_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '前提条件を満たしていない技術はブロック中として読み上げられます。詳細読み上げを使って必要条件などの詳細を確認してください。代替のツリー表示では、右矢印で技術を展開して前提条件、解放要素、後続技術を枝としてたどることもできます。' WHERE Tag = 'LOC_META_50_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '技術ツリーで筆記を見つけて Enter を押し、研究を開始してください。' WHERE Tag = 'LOC_META_51_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '筆記が技術ツリーで現在の研究として読み上げられるようになりました。ツールチップには完了までの残りターン数と現在の進捗が含まれます。' WHERE Tag = 'LOC_META_52_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '技術のツールチップには、研究完了時に解放または発見されるユニット、建造物、遺産、能力、資源も一覧表示されます。' WHERE Tag = 'LOC_META_53A_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Escape を押して技術ツリーを閉じてください。' WHERE Tag = 'LOC_META_54a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'パンテオンの一覧では、上矢印と下矢印で移動するかパンテオン名の一部を入力して探してください。選んだ項目で Enter を押し、確認ダイアログを確認したうえでパンテオンを確定で Enter を押してください。' WHERE Tag = 'LOC_META_129d' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Shift プラス Tab を押してローンチバーを開き、宗教画面とパンテオンの選択肢を選んでください。Ctrl プラス L を押すこともできます。' WHERE Tag = 'LOC_META_129b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Shift プラス Tab を押してローンチバーを開き、[ICON_GreatPerson] 偉人画面を選んでください。F3 を押すこともできます。偉人ツリーで矢印キーを使うか人物名の一部を入力して採用可能な候補を見つけてください。採用にフォーカスが移るまで Tab を押し、Enter を押してください。' WHERE Tag = 'LOC_META_136b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '世界ランキングでは、すべての勝利条件の状況を確認できます。' WHERE Tag = 'LOC_META_119_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Shift プラス Tab を押してローンチバーを開き、世界ランキングを選んでください。F8 を押すこともできます。' WHERE Tag = 'LOC_META_119a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '世界ランキングは総合タブで開きます。表ビューでは、利用可能な勝利タイプごとに各競合文明を比較できます。タブを切り替えるには Ctrl プラス Tab と Ctrl プラス Shift プラス Tab を使います。' WHERE Tag = 'LOC_META_120_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '世界ランキングの他のタブでは、各勝利条件の詳細を確認できます。Alt プラス 1 で画面全体の表表示、Alt プラス 2 でツリー表示を切り替えます。続ける準備ができたら Escape を押してください。' WHERE Tag = 'LOC_META_121_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'チュートリアル中に詳しい情報が必要になったら、Shift プラス Tab を押してローンチバーを開き、シヴィロペディアを選んでください。F1 を押すこともできます。アクセシビリティ MOD セクションでは、CAI の操作方法、ゲーム内コマンド、各画面のナビゲーションも解説しています。' WHERE Tag = 'LOC_META_123_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '政府画面で Ctrl プラス Tab を押し、政策タブに切り替えてください。' WHERE Tag = 'LOC_META_95b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '政策タブで矢印キーを使って空の軍事スロットを見つけて Enter を押してください。政策選択ツリーで矢印キーを使うか規律の一部を入力して見つけ、Enter を押します。同様に空の経済スロットと都市計画でも同じ手順を行ってください。政策を承認にフォーカスが移るまで Tab を押し、Enter を押してください。' WHERE Tag = 'LOC_META_96_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Shift プラス Tab を押してローンチバーを開き、政府画面を選んでください。Ctrl プラス P を押すこともできます。' WHERE Tag = 'LOC_META_93b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '新しい社会制度を選ぶ必要があります。次のステップでは社会制度ツリーが開き、時代と研究ティアごとに社会制度の経路が並んでいるのを確認できます。' WHERE Tag = 'LOC_META_99a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Shift プラス Tab を押してローンチバーを開き、社会制度ツリーを選んでください。Ctrl プラス Shift プラス C を押すこともできます。' WHERE Tag = 'LOC_META_99b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '社会制度ツリーは最初はグリッド表示で開き、その後は最後に選んだ表示を記憶します。表示ドロップダウンにはグリッド、グラフ、ツリーがあり、Alt プラス 1、Alt プラス 2、Alt プラス 3 で順に選択できます。グリッド表示では、ティア内を上下矢印で移動し、ティア間を左右矢印で移動します。社会制度名の一部を入力して検索することもできます。このチュートリアルで次の社会制度は職人技です。' WHERE Tag = 'LOC_META_100_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '社会制度ツリーで職人技を見つけて Enter を押してください。' WHERE Tag = 'LOC_META_100b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'Escape を押して社会制度ツリーを閉じてください。' WHERE Tag = 'LOC_META_100c_BODY' AND Language = 'ja_JP';

-- Trade Route Chooser.
UPDATE LocalizedText SET Text = '交易路選択画面では、到達可能な都市が目的地ツリーに表示されます。上矢印と下矢印で表示中の目的地を移動し、左矢印と右矢印でグループを折りたたんだり展開したりできます。都市名の一部を入力して検索することもできます。交易商を選択した状態で Shift プラス 6 を押すと陸路と海路の到達範囲を聞け、Shift プラス 8 を押すと現在の交易路とその産出物を聞けます。交易施設があると、その後の交易路をより遠くまで伸ばせます。' WHERE Tag = 'LOC_META_144_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '各目的地には距離と産出物が表示されます。目的地ツリーから目的の都市を見つけて Enter を押してください。' WHERE Tag = 'LOC_META_145b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '確認ダイアログで選択した交易路を確認してください。開始が既定のボタンになっているため、Enter を押すと交易路を開始します。開始とキャンセルの間を移動する必要がある場合は、左矢印または右矢印を使ってください。' WHERE Tag = 'LOC_META_145c_BODY' AND Language = 'ja_JP';

-- First-use information keys and later concept-specific guidance.
UPDATE LocalizedText SET Text = '新しいユニットの生産に [ICON_Production] 生産力が必要なように、新しい技術の研究には [ICON_Science] 科学力が必要です。R を押すと、毎ターンの科学力と現在の研究進捗を聞けます。' WHERE Tag = 'LOC_META_111_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '[ICON_Culture] 文化力を蓄積したことで法典が解放され、最初の政府である首長制が使えるようになりました。P を押すと、毎ターンの文化力と現在の社会制度進捗を聞けます。' WHERE Tag = 'LOC_META_93a_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '自分の都市が毎ターン少量の [ICON_Faith] 信仰力を生み出していることに気づいたかもしれません。[NEWLINE][NEWLINE][ICON_Faith] 信仰力は特定の建造物、区域、政策によって少しずつ蓄積されます。F を押すと、現在の信仰力と毎ターンの増加量を聞けます。' WHERE Tag = 'LOC_META_128_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '都市で建造物モニュメントの建設が完了しました。すべての建造物はそれぞれ固有の方法で都市の発展に貢献します。モニュメントは都市が生み出す [ICON_Culture] 文化力を増やし、周囲のヘックスへ国境をさらに広げます。都市タイルにナビゲーションカーソルを合わせるとタイル概要で建造物を聞け、そこで B を押すと建造物や地理情報の詳細を読み上げます。' WHERE Tag = 'LOC_META_40_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '最初の都市の [ICON_Citizen] 人口が 1 から 2 に増えました。都市に十分な食料があり、住民が満たされている限り、人口は増え続けます。都市の [ICON_Citizen] 市民は周囲のタイルや施設で働き、より多くの産出物を生み出します。[ICON_Citizen] 人口が増えるほど [ICON_Science] 科学力による研究、都市の [ICON_Production] 生産力、[ICON_Culture] 文化力による成長も速くなります。都市を選択した状態で Shift プラス 6 を押すと、人口、住宅、建造物を聞けます。' WHERE Tag = 'LOC_META_125_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '労働者が施設を建設できるのは自都市の国境内だけです。[NEWLINE][NEWLINE][ICON_Culture] 文化力を生み出すことで都市の国境が広がり、より多くの資源を利用できるようになります。都市を選択した状態で Shift プラス 4 を押すと、国境拡張の進捗を聞けます。' WHERE Tag = 'LOC_META_38b_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '長距離攻撃ユニットは近接戦闘ユニットより防御力が低い傾向があるため、他の種類の味方ユニットの近くで保護しながら運用してください。ユニットを選択した状態で Shift プラス 6 を押すと、戦闘力、長距離攻撃力または砲撃力、射程を聞けます。' WHERE Tag = 'LOC_META_104_OTHER_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'このチュートリアルの残りの部分では、最初の制覇による勝利を目指します。[NEWLINE][NEWLINE]制覇による勝利の目標は、自分の文明が自国の [ICON_Capital] 首都を最後まで占領し続けている唯一の国になることです。[NEWLINE][NEWLINE]このチュートリアルでは、自国の首都を守りながらライバルの [ICON_Capital] 首都を奪う必要があります。[NEWLINE][NEWLINE]3つの任意目標がこの達成を助けます。Shift プラス Tab を押してローンチバーを開き、チュートリアル目標リストを選んでください。Ctrl プラス Shift プラス T を押すこともできます。チュートリアル目標は通知パネルにも表示されます。' WHERE Tag = 'LOC_META_122_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '不要な [ICON_GreatPerson] 偉人は見送ることができます。見送ると他のプレイヤーがその偉人を獲得できるようになり、決定は取り消せませんが、貯まった [ICON_GreatPerson] 偉人ポイントは次の機会のために温存されます。偉人にフォーカスを合わせて Delete を押すと見送れます。または Tab を押して、その偉人の利用可能な行動ボタンや経歴を確認することもできます。' WHERE Tag = 'LOC_META_140_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = '文明が確立できる [ICON_TradeRoute] 交易路の数には上限があります。商業ハブや港の区域を建設すると上限を増やせます。G を押すと、現在のゴールドと収支に加え、稼働中の交易路と交易路の上限を聞けます。' WHERE Tag = 'LOC_META_142_BODY' AND Language = 'ja_JP';
UPDATE LocalizedText SET Text = 'プレイを進める中で、隣国への対応を考え、相手の戦略を理解するために動きを注意深く見守りましょう。Shift プラス Tab を押してローンチバーを開き外交リボン一覧を選ぶか、F4 を押して遭遇済みの指導者一覧を開き、指導者を選んで Enter を押すと詳細な外交画面を開けます。' WHERE Tag = 'LOC_META_157_BODY' AND Language = 'ja_JP';
