-- Accessibility-specific instructions for active Firaxis tutorial advisor
-- messages and callout bodies. Gameplay explanations remain vanilla unless
-- their presentation depends on visual or pointer-based information.

-- Unit selection, movement, combat, and actions.
UPDATE LocalizedText SET Text = '쉼표 또는 마침표 키를 사용하여 개척자가 선택될 때까지 명령 대기 중인 유닛을 순환하십시오.' WHERE Tag = 'LOC_META_1_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '개척자를 선택한 상태에서 Tab을 눌러 유닛 행동 목록을 여십시오. 위쪽 화살표 및 아래쪽 화살표를 사용하거나 ''도시 건설''의 일부를 입력하여 찾은 다음 Enter를 누르십시오. Alt 플러스 B를 누를 수도 있습니다.' WHERE Tag = 'LOC_META_2_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '쉼표 또는 마침표 키를 사용하여 전사가 선택될 때까지 명령 대기 중인 유닛을 순환하십시오.' WHERE Tag = 'LOC_META_9_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '군사 유닛은 적 유닛의 타일로 이동하여 공격합니다. 전사를 선택한 상태에서 Alt 플러스 M을 누르고 탐색 커서를 야만인 전사로 이동하십시오. 공격을 확정하지 않고 전투 미리 보기를 들으려면 Space를 누르십시오. 상성 및 평가, 양측의 예상 피해량, 전투력, 보정치를 읽어 줍니다. Enter를 한 번 눌러 공격을 대기하면 미리 보기를 들려준 뒤 ''다시 눌러 전투 확정''을 안내합니다. 공격하려면 Enter를 한 번 더 누르십시오.' WHERE Tag = 'LOC_META_10_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '전사 유닛의 [ICON_Movement] 이동 범위는 2입니다. 전사를 선택한 상태에서 Shift 플러스 2를 누르면 남은 이동력을 들을 수 있습니다. 즉시 한 타일 이동하려면 북서쪽은 Alt 플러스 Q 또는 Alt 플러스 숫자패드 7, 북동쪽은 Alt 플러스 E 또는 Alt 플러스 숫자패드 9, 서쪽은 Alt 플러스 A 또는 Alt 플러스 숫자패드 4, 동쪽은 Alt 플러스 D 또는 Alt 플러스 숫자패드 6, 남서쪽은 Alt 플러스 Z 또는 Alt 플러스 숫자패드 1, 남동쪽은 Alt 플러스 C 또는 Alt 플러스 숫자패드 3을 사용하십시오. 지정한 목적지나 먼 목적지로 이동하려면 Alt 플러스 M을 눌러 탐색 커서를 이동하고 Space로 목적지 정보를 확인한 다음 Enter를 누르십시오.' WHERE Tag = 'LOC_META_16_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '평원이나 초원 같은 개방 지형은 [ICON_Movement] 이동력을 1 소모하지만, 숲이나 언덕 등의 험난한 지형은 2 이상을 소모합니다. 탐색 커서를 타일로 이동하고 X를 누르면 이동 비용과 기타 물리적 수치를 들을 수 있습니다.' WHERE Tag = 'LOC_META_17_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Alt 플러스 M을 눌러 탐색 커서를 지시된 목적지로 이동한 다음 Enter를 눌러 전사를 이동하십시오. 월드 스캐너는 모든 타일을 확인하지 않고도 알려진 지도 대상을 찾습니다. 튜토리얼 지도 표시가 나타나면 해당 타일이 ''튜토리얼'' 카테고리에 나열됩니다. 카테고리 이동은 Ctrl 플러스 Page Up 및 Ctrl 플러스 Page Down, 하위 카테고리 이동은 Shift 플러스 Page Up 및 Shift 플러스 Page Down, 그룹 이동은 Page Up 및 Page Down, 항목 이동은 Alt 플러스 Page Up 및 Alt 플러스 Page Down을 사용하십시오. 현재 결과까지의 방향과 거리를 들으려면 End를 누르고, 탐색 커서를 그곳으로 이동하려면 Home을 누르십시오.' WHERE Tag = 'LOC_META_17b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '부족 마을을 탐험하려면 유닛을 해당 타일로 이동하십시오. 전사를 선택한 상태에서 빠른 이동이나 이동 모드를 사용하여 부족 마을 타일로 진입하십시오.' WHERE Tag = 'LOC_META_20_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '정찰병은 [ICON_Movement] 이동력이 3이므로 다른 많은 유닛보다 더 멀리 이동할 수 있습니다. 정찰병을 선택한 상태에서 Shift 플러스 2를 눌러 남은 이동력을 확인한 다음, 빠른 이동이나 이동 모드를 사용하여 미탐험 지역 쪽으로 탐험하십시오.' WHERE Tag = 'LOC_META_21_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '건설자를 선택한 상태에서 빠른 이동이나 이동 모드를 사용하여 도시 옆의 지시된 평원 타일로 이동하십시오.' WHERE Tag = 'LOC_META_23_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '이 타일에서 건설자를 선택한 상태로 Tab을 눌러 ''시설'' 하위 메뉴를 여십시오. 새 목록이 열리면 위쪽 화살표 및 아래쪽 화살표를 사용하거나 ''농장''의 일부를 입력하여 ''시설 건설: 농장''을 찾은 다음 Enter를 누르십시오.' WHERE Tag = 'LOC_META_24_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '건설자는 노동력을 모두 소진하기 전까지 최대 3개의 시설을 건설할 수 있습니다. 이 건설자는 건설 횟수를 1회 사용하여 2회 남았습니다. 건설자를 선택한 상태에서 Shift 플러스 4를 누르면 언제든지 남은 건설 횟수를 들을 수 있습니다.' WHERE Tag = 'LOC_META_26_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '유닛에 여러 턴에 걸친 이동 명령을 내리면 매 턴마다 별도의 명령을 내리지 않아도 됩니다. 유닛을 선택하고 Alt 플러스 M을 누른 다음 탐색 커서를 최종 목적지로 이동하고 Enter를 누르십시오.' WHERE Tag = 'LOC_META_28a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Ctrl 플러스 S를 눌러 탐색 커서를 현재 수도로 이동하거나, 월드 스캐너의 ''도시'' 카테고리에서 찾으십시오. 그런 다음 Alt 플러스 M을 누르고 필요하면 커서를 수도로 되돌린 뒤 Enter를 눌러 전사가 수도로 복귀하도록 명령하십시오.' WHERE Tag = 'LOC_META_28_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '이 석재는 보너스 자원입니다. 도시에 추가 [ICON_Production] 생산력 +1을 제공합니다. 이곳에 채석장을 건설하면 이 보너스가 [ICON_Production] 생산력 +2로 증가합니다. 탐색 커서를 타일로 이동하고 W를 누르면 자원, 산출량, 작업자, 담수 및 소유권 정보를 들을 수 있습니다.' WHERE Tag = 'LOC_META_31a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '빠른 이동을 사용하여 건설자를 북동쪽으로 한 타일 이동해 석재 자원 위로 옮기십시오. 도착한 뒤 Tab을 눌러 ''시설'' 하위 메뉴를 열고 ''시설 건설: 채석장''을 찾아 Enter를 누르십시오.' WHERE Tag = 'LOC_META_31b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '빠른 이동이나 다중 턴 이동 명령을 사용하여 정찰병으로 계속 탐험하십시오.' WHERE Tag = 'LOC_META_35_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '전사를 선택한 상태에서 Alt 플러스 F를 누르십시오. Tab을 눌러 유닛 행동 목록에서 ''요새화''를 찾아 Enter를 누를 수도 있습니다.' WHERE Tag = 'LOC_META_36_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '군사 유닛을 전진시키지 않을 때는 요새화해 두는 것이 유용한 경우가 많습니다. 최대 2턴 동안 요새화하면 공격받을 때 [ICON_Strength] 전투력이 증가합니다. ''요새화''는 유닛 행동 목록에서 사용할 수 있으며 단축키 Alt 플러스 F로도 실행할 수 있습니다.' WHERE Tag = 'LOC_META_36a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '건설자에게 아직 건설 횟수가 1회 남아 있습니다. 선택한 상태에서 Shift 플러스 4를 눌러 건설 횟수를 확인하십시오. [ICON_Production] 생산력을 위해 언덕에 광산을 건설하거나 [ICON_Food] 식량을 위해 평원에 농장을 건설할 수 있습니다. 이동과 건설은 서로 다른 턴에 이루어질 수 있습니다.' WHERE Tag = 'LOC_META_38a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '개척자와 전사를 함께 이동하는 손쉬운 방법은 두 유닛을 호위 대형으로 연결하는 것입니다. 대형 명령은 유닛 행동 목록에 있습니다.' WHERE Tag = 'LOC_META_43a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '개척자 또는 전사 중 하나를 선택하고 Tab을 눌러 다른 유닛과의 ''호위 대형 구축''을 찾은 다음 Enter를 누르십시오.' WHERE Tag = 'LOC_META_43_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '이 목적지는 몇 타일 떨어져 있습니다. 대형을 선택한 상태에서 Alt 플러스 M을 누르고 탐색 커서를 남동쪽의 지시된 목적지로 이동한 다음 Enter를 눌러 이동 명령을 내리십시오. 경로를 따라가며 정찰병으로 자유롭게 탐험할 수도 있습니다.' WHERE Tag = 'LOC_META_44_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '개척자가 행동할 수 있을 때 유닛 행동 목록에서 ''도시 건설''을 사용하거나 Alt 플러스 B를 누르십시오. 남은 [ICON_Movement] 이동력이 없다면 먼저 턴을 종료하십시오.' WHERE Tag = 'LOC_META_57_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '각 [ICON_GreatPerson] 위인은 지정된 지도 위치에서 하나 이상의 특별 보너스를 활성화할 수 있습니다. 위인이 올바른 위치에 있을 때 유닛 행동 목록에서 ''위인 활성화''를 사용하십시오. 보너스를 모두 사용하면 위인은 사라집니다.' WHERE Tag = 'LOC_META_138_BODY' AND Language = 'ko_KR';

-- Map exploration, plots, cities, and spoken information.
UPDATE LocalizedText SET Text = '게임 시작 시에는 도시와 주변 땅이 밝혀져 있지만 나머지 세계는 미탐험 상태입니다. Q, E, A, D, Z, C 키 또는 이에 해당하는 숫자패드 방향 키로 탐색 커서를 이동하십시오. 커서 음성이 미탐험 타일을 안내해 줍니다.' WHERE Tag = 'LOC_META_14_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '전사가 [ICON_Movement] 이동력을 모두 사용하여 이번 턴 행동을 마쳤습니다. 선택한 상태에서 Shift 플러스 2를 누르면 남은 이동력이 없음을 들을 수 있습니다. 생산과 연구가 아직 진행 중이므로 더 결정할 사항이 없습니다.' WHERE Tag = 'LOC_META_19_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '자원은 사치 자원, 전략 자원, 보너스 자원으로 분류됩니다. 사치 자원은 [ICON_Amenities] 쾌적도를 제공하고, 전략 자원은 강력한 유닛을 만들 수 있게 하며, 보너스 자원은 산출량을 추가합니다. 월드 스캐너의 ''자원'' 카테고리에서는 알려진 자원을 이러한 분류와 자원 유형별로 찾을 수 있습니다. 탐색 커서를 타일로 이동하고 W를 누르면 자원 및 산출량 정보를 들을 수 있습니다.' WHERE Tag = 'LOC_META_30_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '도시를 세울 위치를 선택할 때는 주변의 [ICON_Food] 식량, 자원 및 담수를 고려하십시오. 월드 스캐너의 ''추천'' 카테고리에 적합한 정착 위치가 나열되지만, 지금은 튜토리얼이 이미 목적지를 지정해 두었습니다. 주변 땅으로 탐색 커서를 이동하고 W를 눌러 산출량, 자원, 작업자, 담수 및 소유권을 확인하십시오.' WHERE Tag = 'LOC_META_56_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '도시의 규모는 [ICON_Citizen] 인구로 표시됩니다. 도시를 선택하고 물결표를 눌러 요약을 들으십시오.' WHERE Tag = 'LOC_META_103_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '각 도시는 플레이어가 독점적으로 통제할 수 있도록 주변 땅을 영토로 확보합니다. 주변 타일로 탐색 커서를 이동하고 W를 눌러 소유권과 산출량, 담수 여부를 들으십시오. 국경 안의 지형 특성과 자원은 도시에 큰 영향을 미칩니다.' WHERE Tag = 'LOC_META_104_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '각 도시는 매 턴 시작 시 작업 중인 타일로부터 산출량을 생성합니다. 도시를 선택하고 Shift 플러스 7을 눌러 총 산출량을 들으십시오. 개별 타일로 탐색 커서를 이동하고 W를 누르면 해당 타일의 산출량과 작업자 여부를 들을 수 있습니다.' WHERE Tag = 'LOC_META_106_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '도시 경계 내의 각 타일은 산출량을 제공할 수 있습니다. [ICON_Food] 식량은 도시 성장을 이끌고, [ICON_Production] 생산력은 유닛, 건물, 특수지구 및 불가사의를 건설합니다. 도시를 선택하고 성장은 Shift 플러스 3, 총 산출량은 Shift 플러스 7을 눌러 확인하십시오.' WHERE Tag = 'LOC_META_107_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '타일에서 산출량을 얻으려면 [ICON_Citizen] 시민 중 한 명이 그 타일에서 일해야 하며, 각 시민은 하나의 타일에서 일할 수 있습니다. 탐색 커서를 타일에 놓고 W를 눌러 작업 여부를 확인하십시오.' WHERE Tag = 'LOC_META_108_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '특수지구 배치를 시작하면 월드 스캐너의 ''유효한 대상'' 카테고리에 배치 가능한 타일이 나열됩니다. 탐색 커서를 해당 타일들 사이로 이동하고 Space를 눌러 현재 타일의 배치 정보와 인접 세부 정보를 들으십시오.' WHERE Tag = 'LOC_META_81_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '이 타일은 두 가장자리에 산이 있어 이곳에 캠퍼스를 배치하면 턴당 [ICON_Science] 과학 +2를 제공합니다. 배치 모드에서는 탐색 커서 위치에서 Space를 눌러 현재 타일의 배치 및 인접 정보를 들으십시오.' WHERE Tag = 'LOC_META_82_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '탐색 커서를 지정된 타일로 이동하고 Space를 눌러 캠퍼스 배치 정보를 확인한 다음 Enter를 눌러 캠퍼스 건설을 시작하십시오.' WHERE Tag = 'LOC_META_83_BODY' AND Language = 'ko_KR';

-- Production and turn progression.
UPDATE LocalizedText SET Text = '도시를 선택한 상태에서 Tab을 눌러 도시 행동 목록을 열고 ''도시 생산 변경''을 찾아 Enter를 누르십시오. Alt 플러스 백슬래시를 누를 수도 있습니다.' WHERE Tag = 'LOC_META_3_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '생산 선택 창은 유닛, 건물, 특수지구 및 불가사의 트리입니다. 위쪽 화살표 및 아래쪽 화살표로 표시된 항목을 이동하고 왼쪽 화살표 및 오른쪽 화살표로 카테고리를 접거나 펼치십시오. 항목 이름의 일부를 입력하여 찾을 수도 있습니다. 생산하려는 항목에서 Enter를 누르십시오.' WHERE Tag = 'LOC_META_4a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Ctrl 플러스 Space를 눌러 턴을 마치십시오.' WHERE Tag = 'LOC_META_5_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Ctrl 플러스 Space를 눌러 다음 턴으로 진행하십시오.' WHERE Tag = 'LOC_META_13_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Ctrl 플러스 Space를 한 번 더 눌러 다음 턴으로 진행하십시오.' WHERE Tag = 'LOC_META_19b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '도시는 유닛 훈련 외에도 기념비 같은 건물을 건설할 수 있습니다. 생산 트리에서 기념비를 찾아 Enter를 누르십시오.' WHERE Tag = 'LOC_META_27_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '정찰병으로 계속 탐험하십시오. 건설자와 정찰병에 대한 명령을 마쳤으면 Ctrl 플러스 Space를 눌러 턴을 종료하십시오.' WHERE Tag = 'LOC_META_39_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '도시 행동 목록의 ''도시 생산 변경''이나 Alt 플러스 백슬래시로 생산 선택 창을 여십시오.' WHERE Tag = 'LOC_META_41b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '생산 트리에서 개척자를 찾아 Enter를 눌러 훈련을 시작하십시오.' WHERE Tag = 'LOC_META_41_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '생산 트리에서 투석병사를 찾아 Enter를 누르십시오. 생산 품목을 선택했으면 Ctrl 플러스 Space를 눌러 턴을 종료하십시오.' WHERE Tag = 'LOC_META_45_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '품목을 건설하는 데는 시간이 걸립니다. 생산 선택 창의 각 항목은 비용과 완료까지 남은 턴을 읽어 줍니다. 예상 턴 수는 항목의 [ICON_Production] 생산 비용과 도시의 턴당 [ICON_Production] 생산력을 비교하여 계산됩니다. 도시를 선택한 상태에서 Shift 플러스 2를 누르면 현재 생산 품목과 남은 턴을 들을 수 있습니다.' WHERE Tag = 'LOC_META_5b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '생산 트리에서 캠퍼스를 찾아 Enter를 눌러 이 도시에 건설을 시작하십시오.' WHERE Tag = 'LOC_META_80_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '도시를 선택한 상태에서 Alt 플러스 백슬래시 또는 도시 행동 목록으로 ''도시 생산 변경''을 여십시오. 생산 트리에서 도서관을 찾아 Enter를 누르십시오.' WHERE Tag = 'LOC_META_87_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '진행 중인 생산 작업을 보류하고 전투 유닛을 훈련하려면 ''도시 생산 변경''을 열고 생산 트리에서 해당 유닛을 선택하십시오. 이전 항목의 누적 진행도는 유지됩니다.' WHERE Tag = 'LOC_META_90_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '생산 트리에서 건설자를 찾아 Enter를 눌러 훈련을 시작하십시오.' WHERE Tag = 'LOC_META_102_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '이제 이 도시에서 무엇을 생산할지 직접 선택할 차례입니다. 생산 트리에서 유용한 선택지로는 시설 건설을 위한 건설자, 군사력을 위한 전투 유닛, 또는 [ICON_Food] 식량과 [ICON_Housing] 주거공간을 위한 곡창 등이 있습니다.' WHERE Tag = 'LOC_META_110_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '턴 종료를 막는 작업은 Shift 플러스 Space로 들을 수 있습니다. Ctrl 플러스 Shift 플러스 Space를 누르면 전체 턴 차단 작업 목록이 열립니다. 이 도시의 생산이 완료되었으므로 다음에 생산할 품목을 선택해야 합니다.' WHERE Tag = 'LOC_META_11a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '현재 유일한 턴 차단 작업이 ''생산 품목 선택''이므로 Ctrl 플러스 Space를 누르면 바로 열립니다. Ctrl 플러스 Shift 플러스 Space로 턴 차단 작업 목록을 열고 ''생산 품목 선택''을 찾아 Enter를 누를 수도 있습니다.' WHERE Tag = 'LOC_META_11_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '도시의 생산 대기열에 건설자가 추가되었습니다. 완료까지 몇 턴이 걸립니다. 남은 결정 사항이 없으므로 Ctrl 플러스 Space를 눌러 턴을 종료하십시오.' WHERE Tag = 'LOC_META_13a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '도예 연구가 시작되었습니다. 정찰병을 이동한 뒤 Ctrl 플러스 Space를 눌러 턴을 종료하십시오.' WHERE Tag = 'LOC_META_117_BODY' AND Language = 'ko_KR';

-- Research, civics, government, and other screens.
UPDATE LocalizedText SET Text = '''연구 선택''이 현재 턴 행동일 때 Ctrl 플러스 Space를 누르면 연구 선택 창이 열립니다. Ctrl 플러스 Shift 플러스 Space를 눌러 턴 차단 작업 목록을 열고 위쪽 화살표 및 아래쪽 화살표를 사용하거나 ''연구 선택''의 일부를 입력하여 연구 차단 작업을 찾은 다음 Enter를 누를 수도 있습니다.' WHERE Tag = 'LOC_META_6_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '연구 선택 창은 연구 가능 트리에서 열립니다. 위쪽 화살표 및 아래쪽 화살표를 사용하거나 ''채광''의 일부를 입력하여 찾은 다음 Enter를 눌러 연구를 시작하십시오.' WHERE Tag = 'LOC_META_7_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '연구 가능 트리에서 도예를 찾아 Enter를 누르십시오.' WHERE Tag = 'LOC_META_33_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '문명은 항상 기술을 연구하고 있어야 합니다. 채광 연구가 완료되었으므로 턴을 종료하기 전에 다음 기술을 선택해야 합니다.' WHERE Tag = 'LOC_META_116_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '''연구 선택''이 현재 턴 행동일 때 Ctrl 플러스 Space를 눌러 연구 선택 창을 여십시오.' WHERE Tag = 'LOC_META_332_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '연구 가능 트리에서 관개를 찾아 Enter를 누르십시오.' WHERE Tag = 'LOC_META_SELECT_IRRIGATION' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '문자 연구가 완료되었으므로 연구 가능 트리에서 다른 기술을 선택하십시오. 목축업과 청동 기술 모두 유용한 선택입니다.' WHERE Tag = 'LOC_META_84_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '기술적 발견은 선행 조건을 통해 후속 기술로 이어집니다. 기술 발전표는 사회 제도에서 소개된 것과 동일한 격자, 트리 및 그래프 보기를 사용하여 이러한 경로와 각 기술이 잠금 해제하는 항목을 보여줍니다.' WHERE Tag = 'LOC_META_46_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Shift 플러스 Tab을 눌러 실행 바를 열고 기술 발전표를 선택하십시오. Ctrl 플러스 Shift 플러스 R을 누를 수도 있습니다.' WHERE Tag = 'LOC_META_46a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '기술 발전표는 처음에 격자 보기로 열리며 이후에는 마지막으로 선택한 보기를 기억합니다. 격자 보기에서는 시대가 열을 이루고, 각 시대 내에서 연구 단계가 왼쪽에서 오른쪽으로 배열됩니다. 사회 제도표에서 소개된 것과 동일한 화살표 키 및 입력 검색 탐색을 사용하십시오. 보기 드롭다운에는 격자, 그래프, 트리가 있습니다. Alt 플러스 1은 격자, Alt 플러스 2는 그래프, Alt 플러스 3은 트리를 선택합니다. 그래프 보기에서는 오른쪽 화살표로 현재 기술이 잠금 해제하는 기술을 따라가고, 왼쪽 화살표로 선행 기술을 따라가며, 위쪽 화살표 또는 아래쪽 화살표로 마지막 연결에서 갈라지는 대안을 순환합니다. 상세 읽기를 사용하면 초점이 있는 항목의 세부 정보를 한 섹션씩 들을 수 있습니다. Alt 플러스 위쪽 화살표와 Alt 플러스 아래쪽 화살표로 이전 및 다음 섹션을 이동하며 읽고, Alt 플러스 Home과 Alt 플러스 End로 첫 번째 및 마지막 섹션으로 이동하여 읽습니다.' WHERE Tag = 'LOC_META_47_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '완료된 기술은 기술 발전표에서 완료됨으로 안내됩니다. 이제 도예가 완료됨으로 표시됩니다.' WHERE Tag = 'LOC_META_48_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '지금 연구할 수 있는 기술은 기술 발전표에서 연구 가능으로 안내됩니다.' WHERE Tag = 'LOC_META_49_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '선행 조건이 완료되지 않은 기술은 차단됨으로 안내됩니다. 상세 읽기를 사용하여 요구 사항 및 기타 세부 정보를 들으십시오. 대체 트리 보기에서는 오른쪽 화살표로 기술을 펼쳐 선행 조건, 잠금 해제 항목 및 후속 기술을 가지 형태로 탐색할 수도 있습니다.' WHERE Tag = 'LOC_META_50_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '기술 발전표에서 문자를 찾아 Enter를 눌러 연구를 시작하십시오.' WHERE Tag = 'LOC_META_51_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '이제 문자가 기술 발전표에서 현재 연구 중으로 안내됩니다. 툴팁에는 완료에 필요한 턴 수와 현재 진행도가 포함됩니다.' WHERE Tag = 'LOC_META_52_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '기술의 툴팁에는 완료 시 잠금 해제되거나 밝혀지는 유닛, 건물, 불가사의, 능력 및 자원도 나열됩니다.' WHERE Tag = 'LOC_META_53A_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Escape를 눌러 기술 발전표를 닫으십시오.' WHERE Tag = 'LOC_META_54a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '종교관 목록에서 위쪽 화살표 및 아래쪽 화살표를 사용하거나 종교관 이름의 일부를 입력하여 찾으십시오. 원하는 항목에서 Enter를 누르고 확인 대화 상자를 검토한 다음 ''종교관 확정''에서 Enter를 누르십시오.' WHERE Tag = 'LOC_META_129d' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Shift 플러스 Tab을 눌러 실행 바를 열고 종교 화면과 종교관 선택 항목을 여십시오. Ctrl 플러스 L을 누를 수도 있습니다.' WHERE Tag = 'LOC_META_129b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Shift 플러스 Tab을 눌러 실행 바를 열고 [ICON_GreatPerson] 위인 화면을 선택하십시오. F3을 누를 수도 있습니다. 위인 트리에서 화살표 키를 사용하거나 위인 이름의 일부를 입력하여 영입 가능한 후보를 찾으십시오. ''영입''에 초점이 맞춰질 때까지 Tab을 누른 다음 Enter를 누르십시오.' WHERE Tag = 'LOC_META_136b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '세계 랭킹은 모든 승리 조건의 현황을 추적합니다.' WHERE Tag = 'LOC_META_119_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Shift 플러스 Tab을 눌러 실행 바를 열고 세계 랭킹을 선택하십시오. F8을 누를 수도 있습니다.' WHERE Tag = 'LOC_META_119a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '세계 랭킹은 종합 탭에서 열립니다. 표 보기는 사용 가능한 모든 승리 유형에 걸쳐 각 경쟁자를 비교합니다. 탭을 전환하려면 Ctrl 플러스 Tab 및 Ctrl 플러스 Shift 플러스 Tab을 사용하십시오.' WHERE Tag = 'LOC_META_120_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '세계 랭킹의 다른 탭은 각 승리에 대한 세부 정보를 제공합니다. 화면 전체에서 Alt 플러스 1은 표 보기를, Alt 플러스 2는 트리 보기를 선택합니다. 계속할 준비가 되면 Escape를 누르십시오.' WHERE Tag = 'LOC_META_121_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '튜토리얼 중 어떤 내용에 대해 추가 정보가 필요하면 Shift 플러스 Tab을 눌러 실행 바를 열고 문명 백과사전을 선택하십시오. F1을 누를 수도 있습니다. ''접근성 모드'' 항목에는 CAI 조작법, 게임플레이 명령 및 화면 탐색 방법도 정리되어 있습니다.' WHERE Tag = 'LOC_META_123_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '정부 화면에서 Ctrl 플러스 Tab을 눌러 정책 탭으로 전환하십시오.' WHERE Tag = 'LOC_META_95b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '정책 탭에서 화살표 키를 사용하여 비어 있는 군사 슬롯을 찾아 Enter를 누르십시오. 정책 선택 트리에서 화살표 키를 사용하거나 ''규율''의 일부를 입력하여 찾은 다음 Enter를 누르십시오. 비어 있는 경제 슬롯과 ''도시 계획''에 대해서도 같은 작업을 반복하십시오. ''정책 확정''에 초점이 맞춰질 때까지 Tab을 누른 다음 Enter를 누르십시오.' WHERE Tag = 'LOC_META_96_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Shift 플러스 Tab을 눌러 실행 바를 열고 정부 화면을 선택하십시오. Ctrl 플러스 P를 누를 수도 있습니다.' WHERE Tag = 'LOC_META_93b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '이제 새로운 사회 제도를 선택해야 합니다. 다음 단계에서는 사회 제도 경로가 시대와 연구 단계별로 배열된 사회 제도표가 열립니다.' WHERE Tag = 'LOC_META_99a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Shift 플러스 Tab을 눌러 실행 바를 열고 사회 제도표를 선택하십시오. Ctrl 플러스 Shift 플러스 C를 누를 수도 있습니다.' WHERE Tag = 'LOC_META_99b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '사회 제도표는 처음에 격자 보기로 열리며 이후에는 마지막으로 선택한 보기를 기억합니다. 보기 드롭다운에는 격자, 그래프, 트리가 있으며 Alt 플러스 1, Alt 플러스 2, Alt 플러스 3으로 순서대로 선택할 수 있습니다. 격자 보기에서는 한 단계 내에서 위쪽 화살표 및 아래쪽 화살표를, 단계 간 이동에는 왼쪽 화살표 및 오른쪽 화살표를 사용하거나 사회 제도 이름의 일부를 입력하여 찾으십시오. 이 튜토리얼의 다음 사회 제도는 ''장인 정신''입니다.' WHERE Tag = 'LOC_META_100_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '사회 제도표에서 장인 정신을 찾아 Enter를 누르십시오.' WHERE Tag = 'LOC_META_100b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = 'Escape를 눌러 사회 제도표를 닫으십시오.' WHERE Tag = 'LOC_META_100c_BODY' AND Language = 'ko_KR';

-- Trade Route Chooser.
UPDATE LocalizedText SET Text = '교역로 선택 창은 도달 가능한 도시를 목적지 트리로 표시합니다. 위쪽 화살표 및 아래쪽 화살표로 표시된 목적지를 이동하고 왼쪽 화살표 및 오른쪽 화살표로 그룹을 접거나 펼치십시오. 도시 이름의 일부를 입력하여 찾을 수도 있습니다. 상인을 선택한 상태에서 Shift 플러스 6을 누르면 육상 및 해상 교역로 범위를 들을 수 있고, 현재 교역로가 있는 경우 Shift 플러스 8을 눌러 현재 교역로와 산출량을 들을 수 있습니다. 교역소를 세우면 이후 교역로를 더 멀리까지 연결할 수 있습니다.' WHERE Tag = 'LOC_META_144_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '각 목적지에는 거리와 산출량이 포함됩니다. 목적지 트리에서 원하는 도시를 찾아 Enter를 누르십시오.' WHERE Tag = 'LOC_META_145b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '확인 대화 상자에서 선택한 경로를 검토하십시오. ''교역 시작하기''가 기본 버튼이므로 Enter를 누르면 교역로가 시작됩니다. ''교역 시작하기''와 ''취소'' 사이를 이동해야 하면 왼쪽 화살표 또는 오른쪽 화살표를 사용하십시오.' WHERE Tag = 'LOC_META_145c_BODY' AND Language = 'ko_KR';

-- First-use information keys and later concept-specific guidance.
UPDATE LocalizedText SET Text = '새 유닛을 생산할 때 [ICON_Production] 생산력이 필요한 것처럼 새 기술을 연구할 때는 [ICON_Science] 과학이 필요합니다. R을 눌러 턴당 과학 산출량과 현재 연구 진행도를 들으십시오.' WHERE Tag = 'LOC_META_111_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '[ICON_Culture] 문화를 축적하여 첫 번째 정부인 족장제가 포함된 법전을 잠금 해제했습니다. P를 눌러 턴당 문화 산출량과 현재 사회 제도 진행도를 들으십시오.' WHERE Tag = 'LOC_META_93a_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '도시들이 매 턴마다 소량의 [ICON_Faith] 신앙을 생성하고 있음을 눈치채셨을 것입니다.[NEWLINE][NEWLINE][ICON_Faith] 신앙은 특정 건물, 특수지구 및 정책을 통해 시간이 지남에 따라 얻게 됩니다. F를 눌러 신앙 보유량과 턴당 신앙 산출량을 들으십시오.' WHERE Tag = 'LOC_META_128_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '도시에서 기념비 건물 생산을 완료했습니다. 모든 건물은 각기 특정한 방식으로 도시의 발전에 기여합니다. 기념비는 도시가 생성하는 [ICON_Culture] 문화를 증가시켜 추가 타일로 영향력을 확장합니다. 탐색 커서를 도시 타일로 이동해 타일 요약과 함께 건물을 듣거나, 그곳에서 B를 눌러 건물 및 기타 지리 정보를 읽으십시오.' WHERE Tag = 'LOC_META_40_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '첫 번째 도시의 [ICON_Citizen] 인구가 1에서 2로 증가했습니다. 도시에 식량이 충분하고 시민들이 행복하면 도시는 계속 성장합니다. 도시의 [ICON_Citizen] 시민들은 주변 타일과 시설에서 일하며 더 높은 산출량에 기여합니다. [ICON_Citizen] 인구가 많을수록 [ICON_Science] 과학 연구, 도시의 [ICON_Production] 생산력 및 [ICON_Culture] 문화 성장이 더 빨라집니다. 도시를 선택한 상태에서 Shift 플러스 6을 눌러 인구, 주거공간 및 건물 정보를 들으십시오.' WHERE Tag = 'LOC_META_125_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '유의사항: 건설자는 도시 경계 내에서만 시설을 건설할 수 있습니다.[NEWLINE][NEWLINE][ICON_Culture] 문화를 생성하면 도시의 경계가 확장되어 더 많은 자원에 접근할 수 있습니다. 도시를 선택한 상태에서 Shift 플러스 4를 눌러 국경 성장 진행도를 들으십시오.' WHERE Tag = 'LOC_META_38b_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '원거리 유닛은 근접 유닛보다 방어력이 낮은 경향이 있으므로 보호를 위해 다른 유형의 아군 유닛 가까이에 두십시오. 유닛을 선택한 상태에서 Shift 플러스 6을 누르면 전투력, 원거리 또는 포격 전투력 및 사거리를 들을 수 있습니다.' WHERE Tag = 'LOC_META_104_OTHER_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '이 튜토리얼의 나머지 부분은 첫 번째 지배 승리를 달성하는 데 도움이 됩니다.[NEWLINE][NEWLINE]지배 승리의 목표는 플레이어 문명이 자신의 [ICON_Capital] 수도를 차지하고 있는 마지막 문명이 되는 것입니다.[NEWLINE][NEWLINE]이 튜토리얼에서는 상대에게 자신의 수도를 빼앗기지 않으면서 상대의 [ICON_Capital] 수도를 점령해야 합니다.[NEWLINE][NEWLINE]세 가지 선택적 목표가 이를 달성하는 데 도움이 됩니다. Shift 플러스 Tab을 눌러 실행 바를 열고 ''튜토리얼 목표'' 목록을 선택하십시오. Ctrl 플러스 Shift 플러스 T를 누를 수도 있습니다. 튜토리얼 목표는 알림 패널에도 표시됩니다.' WHERE Tag = 'LOC_META_122_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '원하지 않는 [ICON_GreatPerson] 위인은 영입을 넘길 수 있습니다. 그러면 다른 플레이어가 해당 위인을 데려갈 수 있고 결정은 되돌릴 수 없으며, [ICON_GreatPerson] 위인 점수는 다음 기회를 위해 보존됩니다. 위인에 초점을 맞추고 Delete를 눌러 넘기십시오. 또는 Tab을 눌러 해당 위인의 사용 가능한 행동 버튼과 전기를 살펴볼 수도 있습니다.' WHERE Tag = 'LOC_META_140_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '문명은 제한된 수의 [ICON_TradeRoute] 교역로를 개설할 수 있습니다. 상업 중심지와 항만 특수지구가 이 최대치를 늘릴 수 있습니다. G를 눌러 금 보유량과 수입을 활성 교역로 수 및 교역로 최대치와 함께 들으십시오.' WHERE Tag = 'LOC_META_142_BODY' AND Language = 'ko_KR';
UPDATE LocalizedText SET Text = '플레이하는 동안 이웃 문명을 어떻게 대할지 고민하고 이들의 전략을 파악하기 위해 주의 깊게 관찰하십시오. Shift 플러스 Tab을 눌러 실행 바를 열고 ''외교 리본'' 목록을 선택하거나 F4를 눌러 만난 지도자 목록을 연 다음, 지도자에서 Enter를 눌러 해당 지도자의 상세 외교 화면을 여십시오.' WHERE Tag = 'LOC_META_157_BODY' AND Language = 'ko_KR';
