-- 針對啟用中的 Firaxis 教學顧問訊息與標註內文的無障礙專用說明。
-- 除非呈現方式依賴視覺或指標操作，否則保留原版玩法說明。

-- 單位選擇、移動、戰鬥與行動。
UPDATE LocalizedText SET Text = '使用 逗號鍵 或 句號鍵 循環切換已準備好接收指令的單位，直到選定開拓者。' WHERE Tag = 'LOC_META_1_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '選定開拓者後，按 Tab鍵 開啟單位行動清單。使用 上、下方向鍵，或輸入「建立城市」的部分文字以尋找該項目，然後按 Enter鍵。您也可以按 Alt 加 B。' WHERE Tag = 'LOC_META_2_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '使用 逗號鍵 或 句號鍵 循環切換已準備好接收指令的單位，直到選定勇士。' WHERE Tag = 'LOC_META_9_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '軍事單位可透過移動至敵方單位所在的單元格來發動攻擊。選定勇士後，按 Alt 加 M 並將導覽游標移至蠻族勇士。按 空白鍵 可在不執行攻擊的情況下朗讀戰鬥預覽，內容包含交戰雙方與戰況評估、雙方預估傷害、戰鬥力與修正值。按一次 Enter鍵 可準備攻擊，並在聽取預覽後聽到「再按一次以確認戰鬥」。再按一次 Enter鍵 即可發動攻擊。' WHERE Tag = 'LOC_META_10_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '勇士單位擁有 2 點 [ICON_Movement] 移動力。選定勇士後，按 Shift 加 2 可朗讀其剩餘移動力。若要立即移動 1 個單元格，往西北按 Alt 加 Q 或 Alt 加 數字鍵盤 7，往東北按 Alt 加 E 或 Alt 加 數字鍵盤 9，往西按 Alt 加 A 或 Alt 加 數字鍵盤 4，往東按 Alt 加 D 或 Alt 加 數字鍵盤 6，往西南按 Alt 加 Z 或 Alt 加 數字鍵盤 1，往東南按 Alt 加 C 或 Alt 加 數字鍵盤 3。若要前往自選或較遠的目的地，請按 Alt 加 M，移動導覽游標，按 空白鍵 聽取目的地資訊，然後按 Enter鍵。' WHERE Tag = 'LOC_META_16_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '平原與草原等開闊地形僅消耗 1 點 [ICON_Movement] 移動力，而樹林、丘陵及其他崎嶇地形則消耗 2 點或更多。將導覽游標移至單元格並按 X，即可朗讀其移動力消耗與其他地形統計資料。' WHERE Tag = 'LOC_META_17_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Alt 加 M，將導覽游標移至指示的目的地，然後按 Enter鍵 移動您的勇士。世界掃描器無需逐一檢查每個單元格，即可尋找已知的地圖物件。當教學世界標記出現時，其單元格會列在「教學」類別中。使用 Ctrl 加 Page Up鍵 與 Ctrl 加 Page Down鍵 切換類別，Shift 加 Page Up鍵 與 Shift 加 Page Down鍵 切換子類別，Page Up鍵 與 Page Down鍵 切換群組，以及 Alt 加 Page Up鍵 與 Alt 加 Page Down鍵 切換項目。按 End鍵 朗讀目前結果的方向與距離，或按 Home鍵 將導覽游標移至該處。' WHERE Tag = 'LOC_META_17b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '若要探索部落村莊，請將您的一個單位移入其所在的單元格。選定勇士後，使用快速移動或移動模式進入部落村莊單元格。' WHERE Tag = 'LOC_META_20_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '偵察兵擁有 3 點 [ICON_Movement] 移動力，能比許多其他單位走得更遠。選定偵察兵後，按 Shift 加 2 朗讀其剩餘移動力，然後使用快速移動或移動模式朝未探索的土地前進。' WHERE Tag = 'LOC_META_21_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '選定建造者後，使用快速移動或移動模式前往城市旁指定的平原單元格。' WHERE Tag = 'LOC_META_23_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '建造者位於此單元格且處於選定狀態時，按 Tab鍵 並開啟「改良設施」子選單。這會開啟一個新清單；使用 上、下方向鍵 或輸入「農場」的部分文字以尋找「建造改良設施：農場」，然後按 Enter鍵。' WHERE Tag = 'LOC_META_24_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '建造者在耗盡勞動力之前最多可建造 3 座改良設施。此建造者已消耗 1 次使用次數，目前剩餘 2 次。選定建造者後，隨時可按 Shift 加 4 朗讀其剩餘使用次數。' WHERE Tag = 'LOC_META_26_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '單位可以接收多回合移動指令，無需每回合單獨下達指令。選定單位後，按 Alt 加 M，將導覽游標移至最終目的地，然後按 Enter鍵。' WHERE Tag = 'LOC_META_28a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Ctrl 加 S 將導覽游標移至您目前的首都，或在掃描器的「城市」類別中找到它。接著按 Alt 加 M，如有需要請將游標移回首都，然後按 Enter鍵 命令勇士返回該處。' WHERE Tag = 'LOC_META_28_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '這個石頭是加成資源，可為您的城市額外提供 +1 [ICON_Production] 生產力。在此建造採石場可將該加成提升至 +2 [ICON_Production] 生產力。將導覽游標移至單元格並按 W，即可朗讀其資源、產出、作業公民、淡水與擁有權資訊。' WHERE Tag = 'LOC_META_31a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '使用快速移動將建造者往東北移動 1 個單元格至石頭資源上。抵達後，按 Tab鍵，開啟「改良設施」子選單，尋找「建造改良設施：採石場」，然後按 Enter鍵。' WHERE Tag = 'LOC_META_31b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '繼續使用快速移動或多回合移動指令操控偵察兵探索世界。' WHERE Tag = 'LOC_META_35_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '選定勇士後，按 Alt 加 F。您也可以按 Tab鍵，在單位行動清單中找到「駐紮」，然後按 Enter鍵。' WHERE Tag = 'LOC_META_36_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '當軍事單位暫不推進時，讓其駐紮通常相當有用。駐紮最多 2 個回合可在受到攻擊時提升其 [ICON_Strength] 戰鬥力。單位行動清單中可找到「駐紮」，也可以使用快速鍵 Alt 加 F。' WHERE Tag = 'LOC_META_36a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '您的建造者仍剩餘 1 次使用次數。選定它時按 Shift 加 4 可朗讀其使用次數。您可以在丘陵上建造礦井以獲得 [ICON_Production] 生產力，或在平原上建造農場以獲得 [ICON_Food] 食物。移動與建造可能需要分開在不同回合進行。' WHERE Tag = 'LOC_META_38a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '同時移動開拓者與勇士的簡便方法是將兩者編為護航編隊。編隊指令位於單位行動清單中。' WHERE Tag = 'LOC_META_43a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '選定開拓者或勇士其中之一，按 Tab鍵，找到與另一個單位「創建護航編隊」，然後按 Enter鍵。' WHERE Tag = 'LOC_META_43_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '此目的地距離數個單元格遠。選定該編隊，按 Alt 加 M，將導覽游標移至東南方指示的目的地，然後按 Enter鍵 下達移動指令。您可以同時用偵察兵沿途自由探索。' WHERE Tag = 'LOC_META_44_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '當開拓者可以行動時，請使用單位行動清單中的「建立城市」或按 Alt 加 B。若它沒有剩餘 [ICON_Movement] 移動力，請先結束本回合。' WHERE Tag = 'LOC_META_57_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '每位 [ICON_GreatPerson] 偉人皆可在指定的地圖位置啟動一項或多項特殊加成。當偉人抵達正確位置時，使用單位行動清單中的「啟動偉人」。用盡所有加成後，該偉人便會消失。' WHERE Tag = 'LOC_META_138_BODY' AND Language = 'zh_Hant_HK';

-- 地圖探索、單元格、城市與語音資訊。
UPDATE LocalizedText SET Text = '在遊戲開始時，您的城市與附近土地已被揭露，其餘世界則尚未探索。使用 Q、E、A、D、Z 與 C，或對應的數字鍵盤方向移動導覽游標。游標語音會辨識未探索的單元格。' WHERE Tag = 'LOC_META_14_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '勇士已耗盡所有 [ICON_Movement] 移動力，本回合無法再行動。選定它時按 Shift 加 2 可聽到已無剩餘移動力。生產與研究仍在進行中，因此目前沒有其他需要決策的事項。' WHERE Tag = 'LOC_META_19_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '資源分為奢侈品、戰略與加成資源。奢侈品資源提供 [ICON_Amenities] 滿意度，戰略資源可解鎖強力單位，加成資源則能增加產出。掃描器的「資源」類別可依分類與資源類型尋找已知資源。將導覽游標移至單元格並按 W，即可朗讀其資源與產出。' WHERE Tag = 'LOC_META_30_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '選擇建城位置時，請考量附近的 [ICON_Food] 食物、資源與淡水。掃描器的「推薦」類別會列出適合定居的位置，不過本教學已像現在這樣為您選好目的地。將導覽游標移過周圍土地並按 W，可聽取產出、資源、作業公民、淡水與擁有權資訊。' WHERE Tag = 'LOC_META_56_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '城市的規模以其 [ICON_Citizen] 人口表示。選定城市並按 波浪號鍵 可聽取摘要。' WHERE Tag = 'LOC_META_103_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '每座城市都會宣告周圍土地為您的專屬控制範圍。將導覽游標移過附近單元格並按 W，可連同產出與淡水一併聽取擁有權資訊。邊界內的地貌與資源會深刻影響城市發展。' WHERE Tag = 'LOC_META_104_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '每座城市在每回合開始時會從其工作的單元格產生產出。選定一座城市並按 Shift 加 7 可朗讀其總產出。將導覽游標移至單一單元格並按 W，可朗讀該單元格的產出與作業公民狀況。' WHERE Tag = 'LOC_META_106_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '城市邊界內的每個單元格都能提供產出。[ICON_Food] 食物促進城市成長，[ICON_Production] 生產力則用來建造單位、建築、區域與奇觀。選定城市後，按 Shift 加 3 可聽取成長資訊，按 Shift 加 7 可聽取總產出。' WHERE Tag = 'LOC_META_107_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '單元格必須由您的一名 [ICON_Citizen] 公民工作才能提供產出，而每位公民可工作一個單元格。將導覽游標移至單元格並按 W，即可聽取該單元格是否有人工作。' WHERE Tag = 'LOC_META_108_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '開始放置區域時，掃描器的「有效目標」類別會列出可放置的單元格。在其中移動導覽游標並按 空白鍵，即可聽取目前單元格的放置資訊與相鄰加成詳情。' WHERE Tag = 'LOC_META_81_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '此單元格兩側相鄰山脈，可為設於此處的學院每回合提供 +2 [ICON_Science] 科技值。在放置模式中，於導覽游標處按 空白鍵 即可朗讀目前單元格的放置與相鄰加成資訊。' WHERE Tag = 'LOC_META_82_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '將導覽游標移至選定的單元格，按 空白鍵 檢視其學院放置資訊，然後按 Enter鍵 開始建造學院。' WHERE Tag = 'LOC_META_83_BODY' AND Language = 'zh_Hant_HK';

-- 生產與回合推進。
UPDATE LocalizedText SET Text = '選定城市後，按 Tab鍵 開啟城市行動清單，尋找「變更生產項目」，然後按 Enter鍵。您也可以按 Alt 加 反斜線鍵。' WHERE Tag = 'LOC_META_3_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '生產項目選擇器是一個包含單位、建築、區域與奇觀的樹狀清單。使用 上、下方向鍵 移動瀏覽可見項目，使用 左、右方向鍵 摺疊或展開類別。您也可以輸入項目名稱的部分文字以尋找項目。在您想生產的項目上按 Enter鍵。' WHERE Tag = 'LOC_META_4a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Ctrl 加 空白鍵 以結束您的回合。' WHERE Tag = 'LOC_META_5_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Ctrl 加 空白鍵 繼續進入下一回合。' WHERE Tag = 'LOC_META_13_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '再次按 Ctrl 加 空白鍵 繼續進入下一回合。' WHERE Tag = 'LOC_META_19b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '除了訓練單位，城市也可以建造紀念碑等建築。在生產樹中找到「紀念碑」並按 Enter鍵。' WHERE Tag = 'LOC_META_27_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '繼續使用偵察兵進行探索。當您完成對建造者與偵察兵的指令後，按 Ctrl 加 空白鍵 結束本回合。' WHERE Tag = 'LOC_META_39_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '從城市行動清單中的「變更生產項目」開啟生產項目選擇器，或直接按 Alt 加 反斜線鍵。' WHERE Tag = 'LOC_META_41b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在生產樹中找到「開拓者」並按 Enter鍵 開始訓練。' WHERE Tag = 'LOC_META_41_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在生產樹中找到「投石兵」並按 Enter鍵。選定生產項目後，按 Ctrl 加 空白鍵 結束本回合。' WHERE Tag = 'LOC_META_45_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '建造項目需要時間。生產項目選擇器中的每個項目都會播報其花費與完成所需回合數。預估回合數是將項目的 [ICON_Production] 生產力花費與城市的每回合 [ICON_Production] 生產力進行比較。選定城市後，按 Shift 加 2 可朗讀其目前生產項目與剩餘回合數。' WHERE Tag = 'LOC_META_5b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在生產樹中找到「學院」並按 Enter鍵，開始在這座城市建造。' WHERE Tag = 'LOC_META_80_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '選定城市後，使用 Alt 加 反斜線鍵 或城市行動清單開啟「變更生產項目」。在生產樹中找到「圖書館」並按 Enter鍵。' WHERE Tag = 'LOC_META_87_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '若要暫停目前的生產任務並改為訓練戰鬥單位，請開啟「變更生產項目」，並在生產樹中選擇該單位。先前的項目會保留已累積的進度。' WHERE Tag = 'LOC_META_90_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在生產樹中找到「建造者」並按 Enter鍵 開始訓練。' WHERE Tag = 'LOC_META_102_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '現在由您決定這座城市要生產什麼。生產樹中實用的選項包括用來建設改良設施的建造者、壯大軍力的戰鬥單位，或提供 [ICON_Food] 食物與 [ICON_Housing] 住房的糧倉。' WHERE Tag = 'LOC_META_110_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Shift 加 空白鍵 可聽取阻擋結束回合的任務。按 Ctrl 加 Shift 加 空白鍵 可開啟完整的待辦回合行動清單。此城市的生產已完成，因此您必須選擇下一個生產項目。' WHERE Tag = 'LOC_META_11a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '「選擇生產項目」是目前唯一的待辦回合行動，因此直接按 Ctrl 加 空白鍵 即可開啟。您也可以按 Ctrl 加 Shift 加 空白鍵 開啟待辦回合行動清單，找到「選擇生產項目」後按 Enter鍵。' WHERE Tag = 'LOC_META_11_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '建造者已加入城市的生產佇列，需要數個回合才能完成。目前沒有其他待決事項，請按 Ctrl 加 空白鍵 結束本回合。' WHERE Tag = 'LOC_META_13a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '製陶術的研究已經開始。移動偵察兵後，按 Ctrl 加 空白鍵 結束本回合。' WHERE Tag = 'LOC_META_117_BODY' AND Language = 'zh_Hant_HK';

-- 研究、市政、政體與其他畫面。
UPDATE LocalizedText SET Text = '當「選擇研究」為目前的回合行動時，按 Ctrl 加 空白鍵 即可開啟研究選擇器。您也可以按 Ctrl 加 Shift 加 空白鍵 開啟待辦回合行動清單，使用 上、下方向鍵 或輸入「選擇研究」的部分文字找到該研究待辦項目，然後按 Enter鍵。' WHERE Tag = 'LOC_META_6_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '研究選擇器會在「可研究的科技」樹狀清單開啟。使用 上、下方向鍵 或輸入「採礦業」的部分文字以尋找它，然後按 Enter鍵 開始研究。' WHERE Tag = 'LOC_META_7_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在「可研究的科技」樹狀清單中找到「製陶術」並按 Enter鍵。' WHERE Tag = 'LOC_META_33_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '您的文明必須隨時都在研究一項科技。採礦業已經完成，因此在結束本回合前，您必須選擇下一項要研究的科技。' WHERE Tag = 'LOC_META_116_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '當「選擇研究」為目前的回合行動時，按 Ctrl 加 空白鍵 開啟研究選擇器。' WHERE Tag = 'LOC_META_332_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在「可研究的科技」樹狀清單中找到「灌溉」並按 Enter鍵。' WHERE Tag = 'LOC_META_SELECT_IRRIGATION' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '寫作已完成，請從「可研究的科技」樹狀清單中選擇另一項科技。畜牧業與鑄銅術都是不錯的選擇。' WHERE Tag = 'LOC_META_84_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '科技發現會透過前置條件通往更進階的科技。科技樹會顯示這些路線以及每項科技解鎖的內容，並採用與市政樹相同的網格、樹狀與圖表檢視。' WHERE Tag = 'LOC_META_46_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Shift 加 Tab鍵 開啟啟動列並選擇「科技樹」。您也可以按 Ctrl 加 Shift 加 R。' WHERE Tag = 'LOC_META_46a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '科技樹最初會以網格檢視開啟，之後會記住上次選取的檢視模式。在網格檢視中，時代以欄排列，研究層級則在每個時代內由左至右排列。請使用與市政樹相同的方向鍵與輸入搜尋導覽方式。檢視下拉式選單包含網格、圖表與樹狀檢視。Alt 加 1 選擇網格，Alt 加 2 選擇圖表，Alt 加 3 選擇樹狀。在圖表檢視中，右方向鍵 會跟隨目前聚焦科技所解鎖的後續科技，左方向鍵 會跟隨前置科技，而 上方向鍵 或 下方向鍵 會從上一個連線循環切換其他分支選項。聚焦控制項朗讀器可讓您逐區段聽取聚焦項目的詳細資訊。Alt 加 上方向鍵 與 Alt 加 下方向鍵 可移至並朗讀上一個與下一個區段，Alt 加 Home鍵 與 Alt 加 End鍵 則跳至並朗讀第一個與最後一個區段。' WHERE Tag = 'LOC_META_47_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '已完成的科技在科技樹中會播報為「已完成」。製陶術現在已標記為已完成。' WHERE Tag = 'LOC_META_48_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '目前可研究的科技在科技樹中會播報為「可用」。' WHERE Tag = 'LOC_META_49_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '前置條件尚未完成的科技會播報為「已鎖定」。使用聚焦控制項朗讀器可聽取其需求條件與其他詳細資訊。在替代的樹狀檢視中，您也可以按 右方向鍵 展開科技，以分支方式瀏覽其前置科技、解鎖內容與後續科技。' WHERE Tag = 'LOC_META_50_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在科技樹中找到「寫作」並按 Enter鍵 開始研究。' WHERE Tag = 'LOC_META_51_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '寫作現在會在科技樹中播報為目前正在研究的科技。其工具提示包含完成所需回合數與目前進度。' WHERE Tag = 'LOC_META_52_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '科技的工具提示也會列出完成後所解鎖或揭示的單位、建築、奇觀、能力與資源。' WHERE Tag = 'LOC_META_53A_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Escape鍵 關閉科技樹。' WHERE Tag = 'LOC_META_54a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在萬神殿清單中，使用 上、下方向鍵 或輸入萬神殿名稱的部分文字以尋找項目。在您選擇的項目上按 Enter鍵，檢視確認對話方塊，然後在「確認萬神殿」上按 Enter鍵。' WHERE Tag = 'LOC_META_129d' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Shift 加 Tab鍵 開啟啟動列，並選擇「宗教」畫面及其萬神殿選項。您也可以按 Ctrl 加 L。' WHERE Tag = 'LOC_META_129b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Shift 加 Tab鍵 開啟啟動列並選擇 [ICON_GreatPerson] 「偉人」畫面。您也可以按 F3。在偉人樹狀清單中，使用方向鍵或輸入該偉人名稱的部分文字，找到可招募的候選人。按 Tab鍵 直到聚焦於「招募」，然後按 Enter鍵。' WHERE Tag = 'LOC_META_136b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '世界排名追蹤每項勝利條件的狀態。' WHERE Tag = 'LOC_META_119_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Shift 加 Tab鍵 開啟啟動列並選擇「世界排名」。您也可以按 F8。' WHERE Tag = 'LOC_META_119a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '世界排名預設開啟「總體」分頁。表格檢視會比較每位競爭對手在各項可用勝利類型中的進度。使用 Ctrl 加 Tab鍵 與 Ctrl 加 Shift 加 Tab鍵 切換分頁。' WHERE Tag = 'LOC_META_120_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '世界排名的其他分頁提供每種勝利類型的詳細資訊。Alt 加 1 選擇畫面中的表格檢視，Alt 加 2 選擇樹狀檢視。準備好繼續時按 Escape鍵。' WHERE Tag = 'LOC_META_121_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '如果您對教學中的某些內容需要更多資訊，請按 Shift 加 Tab鍵 開啟啟動列並選擇「文明百科」。您也可以按 F1。「無障礙模組」章節也記載了 CAI 控制項、遊戲指令與畫面導覽方式。' WHERE Tag = 'LOC_META_123_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在政體畫面中，按 Ctrl 加 Tab鍵 切換至「政策」分頁。' WHERE Tag = 'LOC_META_95b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在「政策」分頁中，使用方向鍵找到空的軍事槽位並按 Enter鍵。在政策選擇器樹狀清單中，使用方向鍵或輸入「紀律」的部分文字找到它，然後按 Enter鍵。對空的經濟槽位與「城市規劃」重複相同操作。按 Tab鍵 直到聚焦於「確認政策」，然後按 Enter鍵。' WHERE Tag = 'LOC_META_96_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Shift 加 Tab鍵 開啟啟動列並選擇「政體」畫面。您也可以按 Ctrl 加 P。' WHERE Tag = 'LOC_META_93b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '您現在需要選擇一項新市政。下一步將開啟市政樹，其中市政路線依時代與研究層級排列。' WHERE Tag = 'LOC_META_99a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Shift 加 Tab鍵 開啟啟動列並選擇「市政樹」。您也可以按 Ctrl 加 Shift 加 C。' WHERE Tag = 'LOC_META_99b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '市政樹最初會以網格檢視開啟，之後會記住上次選取的檢視模式。檢視下拉式選單包含網格、圖表與樹狀檢視；Alt 加 1、Alt 加 2 與 Alt 加 3 依序選擇這些模式。在網格檢視中，使用 上、下方向鍵 在同一層級內移動，使用 左、右方向鍵 在不同層級間移動，或輸入市政名稱的部分文字以尋找它。「技藝」是本教學的下一項市政。' WHERE Tag = 'LOC_META_100_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在市政樹中找到「技藝」並按 Enter鍵。' WHERE Tag = 'LOC_META_100b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '按 Escape鍵 關閉市政樹。' WHERE Tag = 'LOC_META_100c_BODY' AND Language = 'zh_Hant_HK';

-- 貿易路線選擇器。
UPDATE LocalizedText SET Text = '貿易路線選擇器會在目的地樹狀清單中顯示可抵達的城市。使用 上、下方向鍵 瀏覽可見目的地，使用 左、右方向鍵 摺疊或展開群組。您也可以輸入城市名稱的部分文字以尋找它。選定商人後，按 Shift 加 6 可朗讀其陸路與海路貿易範圍，若有進行中的路線，按 Shift 加 8 可朗讀其目前路線與產出。貿易站可以將後續的路線延伸得更遠。' WHERE Tag = 'LOC_META_144_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '每個目的地皆會包含距離與產出資訊。在目的地樹狀清單中找到您想要的城市並按 Enter鍵。' WHERE Tag = 'LOC_META_145b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在確認對話方塊中檢視所選路線。「開始安排路線」為預設按鈕，因此直接按 Enter鍵 即可啟動路線。如需在「開始安排路線」與「取消」之間移動，請使用 左方向鍵 或 右方向鍵。' WHERE Tag = 'LOC_META_145c_BODY' AND Language = 'zh_Hant_HK';

-- 初次使用資訊按鍵與後續特定概念指引。
UPDATE LocalizedText SET Text = '正如建造新單位需要 [ICON_Production] 生產力推動，研究新科技則需要 [ICON_Science] 科技值推動。按 R 可朗讀您每回合的科技值與目前研究進度。' WHERE Tag = 'LOC_META_111_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '透過累積 [ICON_Culture] 文化值，您剛剛解鎖了「法典」，其中包含您的第一個政體：酋邦。按 P 可朗讀您每回合的文化值與目前市政進度。' WHERE Tag = 'LOC_META_93a_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '您可能已注意到您的城市每回合都在產生少量 [ICON_Faith] 信仰值。[NEWLINE][NEWLINE][ICON_Faith] 信仰值會隨時間從特定建築、區域與政策中獲得。按 F 可朗讀您的信仰值餘額與每回合信仰值產出。' WHERE Tag = 'LOC_META_128_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '您的城市已完成紀念碑建築的建造。所有建築都會以特定方式促進城市發展。紀念碑能增加城市產生的 [ICON_Culture] 文化值，將其影響力擴展至更多六角格。將導覽游標移至城市單元格，可隨單元格摘要一併聽取其建築，或在該處按 B 朗讀其建築與其他地理詳情。' WHERE Tag = 'LOC_META_40_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '您第一座城市的 [ICON_Citizen] 人口已從 1 成長至 2。只要城市食物充足且人民幸福，就會持續成長。城市的 [ICON_Citizen] 公民在周圍單元格與改良設施上工作，帶來更高的產出。較高的 [ICON_Citizen] 人口有助於加快 [ICON_Science] 科技研究、提升城市 [ICON_Production] 生產力並加速 [ICON_Culture] 文化發展。選定城市後，按 Shift 加 6 可朗讀其人口、住房與建築資訊。' WHERE Tag = 'LOC_META_125_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '請記住：建造者只能在您的城市邊界內建造改良設施。[NEWLINE][NEWLINE]透過產生 [ICON_Culture] 文化值，您的城市邊界將會擴張，讓您取得更多資源。選定城市後，按 Shift 加 4 可朗讀其邊界擴張進度。' WHERE Tag = 'LOC_META_38b_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '遠程單位的防禦力通常低於近戰單位，因此最好讓它們靠近其他類型的友方單位以獲得保護。選定單位後，按 Shift 加 6 可朗讀其戰鬥力、遠程或轟炸戰鬥力以及射程。' WHERE Tag = 'LOC_META_104_OTHER_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '本教學的其餘部分將協助您達成第一個統治勝利。[NEWLINE][NEWLINE]統治勝利的目標，是讓您的文明成為最後一個仍保有自身 [ICON_Capital] 首都城市的文明。[NEWLINE][NEWLINE]在本教學中，您必須攻佔對手的 [ICON_Capital] 首都，同時阻止對手奪取您的首都。[NEWLINE][NEWLINE]有三項可選目標能協助您達成此勝利。按 Shift 加 Tab鍵 開啟啟動列並選擇「教學目標」清單。您也可以按 Ctrl 加 Shift 加 T。教學目標也會顯示在通知面板中。' WHERE Tag = 'LOC_META_122_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '您可以放棄不想要的 [ICON_GreatPerson] 偉人。其他玩家隨後便有機會招募該名偉人，此決定無法逆轉，而您的 [ICON_GreatPerson] 偉人點數將會保留供日後使用。聚焦於該名偉人並按 Delete鍵 即可放棄。或者，按 Tab鍵 瀏覽該偉人可用的行動按鈕與傳記。' WHERE Tag = 'LOC_META_140_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '您的文明可建立的 [ICON_TradeRoute] 貿易路線數量有限。商業中心與港口區域可增加此容量上限。按 G 可朗讀您的金幣餘額與收入，以及目前啟用的貿易路線與路線容量。' WHERE Tag = 'LOC_META_142_BODY' AND Language = 'zh_Hant_HK';
UPDATE LocalizedText SET Text = '在遊玩過程中，請思考如何與鄰國應對，並仔細觀察他們以了解其戰略。按 Shift 加 Tab鍵 開啟啟動列並選擇「外交資訊列」清單，或按 F4 開啟您已遇見的領袖清單，接著在某位領袖上按 Enter鍵 開啟該領袖的詳細外交畫面。' WHERE Tag = 'LOC_META_157_BODY' AND Language = 'zh_Hant_HK';
