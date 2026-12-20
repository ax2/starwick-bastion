# 星炬堡垒 · Starwick Bastion

守住浮空城的最后一盏星炬。三路敌军正逼近城门，手里只有一对可以合成的守卫。现在合成能打穿一路敌军。留到首领抬手时再合成，又能打断致命一击。

An offline, portrait merge tower defense game for touch and mouse, built with **Godot 4.6.2** and GDScript. The game interface is in Simplified Chinese. The source includes all art, music, fonts and sound effects.

<p>
  <img src="docs/home.png" width="31%" alt="浮空城主界面">
  <img src="docs/battle.png" width="31%" alt="熔谷龙巢首领施法预警">
  <img src="docs/merge.png" width="31%" alt="合成冲击击中整路敌军">
</p>

## 开始游戏

用 Godot 4.6.2 标准版导入 `game/project.godot` 并按 F5。首次打开需要导入资源。也可在仓库根目录执行以下命令。

```sh
godot --headless --path game --import
godot --path game
```

第一次玩可以先点主界面右上角的「?」。在作战手册中拖动两名青羽，合成后召唤一名新守卫。练习可以无限重来，战斗中也能从暂停菜单进入，练习不会影响存档或消耗资源。

1. 选择「开始守卫」。跟随提示把成对的守卫拖到一起，获得一名二星守卫。点空位即可在指定位置召唤下一名守卫。备战没有倒计时。
2. 点击「迎战」。同种同星合成，最高五星。不同守卫换位，空位可移动。也可以依次点两个格子代替拖动。选中守卫后可回收晶石。
3. 本路优先开火，跨路支援通常只有 60% 伤害。点击敌人让射程内的守卫集火，再点一次取消。三星解锁专长，五星跨路全伤。
4. 红色路线亮起时，在这一路的任意一列合成或在读条结束前打掉首领 34% 的最大生命可打断施法。右下角的英雄技能需要蓄满能量，可在英雄页开启自动施放。
5. 守住五波即获胜，城防剩余至少一半获两星，满城防获三星。失败后可参考战报中的薄弱路线调整阵容。

| Windows 快捷键 | 功能 |
| --- | --- |
| 空格 | 迎战、暂停、继续 |
| Q / E | 召唤 / 英雄技能 |
| R / F | 扩建 / 收起或展开阵地 |
| Tab | 切换 1 倍和 2 倍速 |
| Esc | 返回或暂停 |

## 立即试用 24 人阵地

<p>
  <img src="docs/practice-full.png" width="31%" alt="阵地演练预置 24 人">
  <img src="docs/practice-shape.png" width="31%" alt="六列独立调整，左五、中三、右五">
  <img src="docs/practice-compare.png" width="31%" alt="同一场景下 18 人与 24 人的对照战报">
</p>

主城点 **试炼 → [演练 6 至 24 人](docs/practice-entry.png)**。在阵地图上划出想要的形状，也可选整排预设或逐列按加减号，点「准备演练」就能带着预览的守卫进入[备战](docs/practice-start.png)。战斗中能继续合成、换位、扩建和增援。每次演练只有一波，初始 700 枚演练晶石，采用当前队伍和英雄养成。没有局外奖励，不消耗补给，不修改正式战役或续战进度。

| 场景 | 练习目标 |
| --- | --- |
| 星桥潮涌 | 守住 30 名来敌，结束时满城防 |
| 冰峡疾袭 | 拦下所有突袭者 |
| 魔龙吐息 | [打断两次施法](docs/practice-dragon.png)并击退首领，魔龙突破即失败 |
| 沙隙伏兵 | 在紫色预警路合成，封印沙隙并守住城门 |

轻松、标准、强敌和极限各有独立记录。相同场景的敌人出场顺序和基础进攻路线固定，便于比较不同阵型。结果显示当前和上一次同场景、同难度的入场人数、城防、时间与合成数。中途退出不更新结果，关闭游戏后演练对照清空。

### 划线调整列高

<p>
  <img src="docs/paint-heights.png" width="31%" alt="从左侧第四排划向右侧第一排">
  <img src="docs/paint-preview.png" width="31%" alt="松手后阵地左七、中五、右三，共十五人">
  <img src="docs/paint-charge.png" width="31%" alt="战役调整阵位时，预览还差十二晶石">
</p>

- 演练中，按住左下角的第四排，划到右上角的第一排。松手就能得到左 7 人、中 5 人、右 3 人的阶梯阵型。每列从上到下对应 1 至 4 排。反向划动可以重设经过的列，划出阵地图松手取消，点「撤销」能退回整笔。
- 实战中点「扩建 → 多列调整」也能划。会保留第一排和已驻守的位置。上方实时显示容量和晶石，松手只预览方案。点「确认调整」或对应的花费、退回按钮才会更改战场。图中从 6 位扩至 15 位需要 48 晶石，手头 36 枚还缺 12 枚。可以改为[免费的 12 位阶梯阵地](docs/paint-finish.png)。
- 演练里的「撤销」也支持加减号和整排预设，独立于场景和压力设置。两个界面各保留最近 32 次阵位调整。

### 常用阵型册

<p>
  <img src="docs/plans-ready.png" width="31%" alt="在演练保存 15 位阶梯阵型">
  <img src="docs/plans-budget.png" width="31%" alt="实战比较不加价 12 位、按余额 14 位、全部 15 位">
  <img src="docs/plans-result.png" width="31%" alt="在战役确认 14 位方案">
</p>

1. [演练](docs/plans-entry.png)里划出阵型，点「阵型册」并选择空位，点「存入方案」。三份方案在三支队伍间通用，退出游戏后仍然保留。只有六列的排数会被保存。覆盖与清空另有确认。
2. 在另一局点「扩建 → 多列调整 → 阵型册」。可在[左右翻转](docs/plans-mirror.png)后套用，返回多列调整预览实际花费。保留原有守卫及其所需的[驻守位置](docs/plans-protected.png)。阵型册不会自动把演练中的守卫和晶石带入战役。
3. 以新档的 36 枚晶石复用 15 位阵型。[不加价](docs/plans-free.png)能重新分配至多 12 个免费位置，[按余额](docs/plans-limited.png)可摆 14 位，确认花费 28 枚。套用「全部」会在多列调整显示差额，需要足够晶石才能确认。以前付过费的阵位也可以免费移位，缩减后的差额按原规则退回。
4. 套用后仍可划线修改或整步撤销。演练会使用当前编队预置守卫，实战只在确认后改动阵位，新增空位仍需召唤。

## 从单排到 24 人

<p>
  <img src="docs/slim.png" width="31%" alt="新档一队六位开局">
  <img src="docs/compact.png" width="31%" alt="保留第 4 列后排守卫，另外两路都是单排">
  <img src="docs/slim-stack.png" width="31%" alt="同样的十二个免费阵位，左路八位、中路和右路各两位">
</p>

新存档一队从单排 6 位开局，已有 4 名守卫。另外两队默认双排。旧档保留原来的站位和设置。想改成单排，点「编队 → 布阵 → 精简 → 守中 → 启用」。守左、守右也能直接摆成单排。队伍会记住选择。

战斗中点「扩建 → 多列调整 → 最少阵位 → 确认调整」只保留前排、已有守卫和他们前方的位置。四人均在前排时可收至单排 6 位。选择「均衡」时，青羽有一人在后排，精简后为 [7 位](docs/slim-plan.png)。仍可拖动、换位、定点召唤和合成。

城墙在 720 × 1280 逻辑视口占 103 像素高（单排）、187 像素（双排）、311 像素（四排），收起后统一为 78 像素。这里只计算部署区，另有 146 像素高的操作栏。三路独立增高，六列各有 1 至 4 排。无人驻守的后排可以重新分配，前 12 位免费，形成 4,096 种列高组合。

### 短屏和开孔

<p>
  <img src="docs/phone-opening.png" width="31%" alt="安卓小屏中路独立加高">
  <img src="docs/phone-plan.png" width="31%" alt="安卓小屏预览新增七位">
  <img src="docs/phone-built.png" width="31%" alt="安卓小屏 14 人阵地">
</p>

上图为 Android 15 模拟器的实际运行画面。游戏读取手机的安全区。以 720 × 1280、顶部预留 128 像素为例，战场保留 720 像素宽，单排六位的触摸范围仍是 108 × 84。长菜单独立居中缩放，拖动和点按同步换算。切到后台或改变窗口尺寸会取消正在拖动的指令。

### 可扩建城墙

<p>
  <img src="docs/staircase.png" width="31%" alt="右路单独扩建，左中保留视野">
  <img src="docs/move-slot.png" width="31%" alt="空阵位从右路免费移到左路">
  <img src="docs/fold.png" width="31%" alt="以三路驻军概览代替展开的城墙">
</p>

- [双排城墙](docs/wall.png) 每路两列。双排开局 12 位，精简开局 6 至 10 位，在备战或交战中点「扩建」，选择任一列的加号，确认后加一位。全场最多 24 位。第 13 位花 12 枚晶石，此后每次多 4 枚，扩建仅本局生效。[扩建菜单](docs/expand.png) 打开时暂停战斗。
- 加盖只会升高相应路线。相邻列出现「扩建」时可以直接点它预选该列。点一个末端空位的「移 / 退」，再点另一列的加号即可免费移位。容量超过 12 时选「撤回」，会退还最近一档扩建价格。免费阵位撤回时不返晶石。举例来说，买了两位共花 28 枚，撤回其中任一列的末端空位都可拿回 16 枚，剩下一位再退 12 枚。首排和有人驻守的位置不能撤回。第二排空位可以在多列页面调整。
- 单击「召唤」优先填入最新的扩建空位。点空位可以直接指定目的地。前排射程远，后排适合补漏。潮歌能帮助上下左右实际相邻的守卫。选中潮歌时，有效的邻位会出现青色提示。朝预警路线的任一阵位合成都能打断。
- 「收起」只显示三路的代表守卫、人数和容量，仍可攻击、召唤和使用英雄技能。点城墙或「展开」就能继续布阵。
- [查看 24 人满编时的合成高亮](docs/wide.png)。这张功能样例使用指定星级和晶石。也可以查看[满编实战](docs/full-play.png)、[同一帧收起的样子](docs/full-small.png)与[各列分布](docs/full-view.png)。后三张由初始档菲洛和一队在无尽模式自动操作取得，从单排 6 位出发，只用战斗收入补开 6 个免费位置、购买 12 个扩建位和召唤 20 名守卫。第 10 波击杀累计 117 时达到 24 人，余 2 晶石。
- 升级前的九格续战会把每名守卫带回原来那一路，补齐三个空位。游戏在波次起点存档，本波内的调整会随下一次存档保留。

### 收起后如何合成

<p>
  <img src="docs/tray-hint.png" width="31%" alt="左右路线兵力和可合成路线的青色双箭头">
  <img src="docs/tray-preview.png" width="31%" alt="上滑左路将两位青羽合到左前排">
  <img src="docs/tray-target.png" width="31%" alt="24 人满编实战中选择中路落点">
</p>

从要反击的路线条向上滑。双箭头代表有同种同星的搭档。每张卡代表一个落点，最多八张。拖到卡片上，手指上方会显示移动方向、结果星级和整路冲击能命中多少人。卡片高亮后松手即合成，滑回城墙取消。操作过程中战斗继续，点按城墙仍可展开。

- 同路有伙伴时优先取同路，其次取其他路线的富余守卫，同等条件先取后排。只剩最后一名守卫的路线会有[空防警告](docs/tray-caution.png)。想指定另一名守卫时，展开后拖动即可。
- 预警出现时，选择正确的落点能打断首领、清除封锁或[封印沙隙](docs/tray-seal.png)。[成功后](docs/tray-sealed.png)仍然收起，可以继续拖动召唤补位。空防与沙隙图使用指定战局演示。

### 一次调整多列

<p>
  <img src="docs/multi-price.png" width="31%" alt="左右路各新增一位，预计花费 28 晶石">
  <img src="docs/multi-change.png" width="31%" alt="把左路无人使用的扩建位调整至中路">
  <img src="docs/multi-return.png" width="31%" alt="撤回两处空位，退还 28 晶石">
</p>

点「扩建 → 多列调整」。每一列用上方的加号加位，下方的减号撤位。绿色标记新增，红色标记移出。按最终容量算差价，在不同列移入和移出相同数量不收费。例图中一共花了 28 晶石，依次调整两路后退回两位，余额回到 36。

- 「按余额扩建」按现有晶石预览能加几位，优先补齐较短的列。「收至两排」只撤下第三、四排可移出的空位，保留已驻守位置和它们依赖的阵位。「最少阵位」还会撤下可移出的第二排。
- 预览可以反复修改、撤销或恢复原状。预览时战斗暂停，按确认才生效。点「取消」直接返回战场。「单列调整」或系统返回键会回到单列页面。

### 满员时也能召唤

<p>
  <img src="docs/relief-aim.png" width="31%" alt="单排满员后，拖到右路增援">
  <img src="docs/relief-fold.png" width="31%" alt="收起状态指定增援左路">
  <img src="docs/relief-gap.png" width="31%" alt="不等高时，直接拖到增援小格">
</p>

- 阵地满员并且少于 12 位时，点击「召唤」会先免费补一个阵位，优先填同路两列的高度差，再选矮列。只收守卫本身的召唤费。
- 按住「召唤」上拖，满路上方出现临时增援区。拖到指定路补开一位，也可以拖到列内标有「增援」的小格。收起后拖到满路也能补开。松手前先看费用和目标路线。
- 当已有 12 个阵位，新增的阵位都需要单独确认。召唤和拖动不会自动支付扩建费。点「扩建」可提前加盖或重排空位。

### 试放时看射程

<p>
  <img src="docs/range-near.png" width="31%" alt="前排青羽能打到左路夜翼">
  <img src="docs/range-far.png" width="31%" alt="左路第四排射程更短，改为支援中路">
  <img src="docs/range-merge.png" width="31%" alt="合成冲击对整路所有敌人生效">
</p>

点一个守卫，或拖动到另一个格子，就能在战场上[看射程和瞄准目标](docs/range-play.png)。拖动召唤时也可以预览。点战场空白处或松开拖动即可退出。选中时，回收按钮在左下角，晶石余额显示在旁边。

- 青色实线标出本路最远的普攻位置，蓝色虚线标出支援范围。线下至城墙都可攻击。手动集火只对射程内的敌人有效。普通支援是 60%，有「连携战阵」升到 90%，「断援」誓约使这两个数值再减半。[五星](docs/range-full.png)跨路保留 100%。
- 角标和底栏提示当前目标与兵种倍率。这个倍率只描述兵种克制。实际伤害还取决于支援、技能和敌人状态。敌人继续移动，开火前可能换目标。射程说明会避开血条，敌人密集时只保留边线。
- 正在[封锁](docs/range-lock.png)的路线用红色提示。拖到可以合成的同伴上，金色区域覆盖整路，并提示当前会被冲击命中的敌人数。打断、解除封锁和沙隙封印仍看落点所在路。

### 拖动召唤

<p>
  <img src="docs/aim-cell.png" width="31%" alt="把青羽拖至选中的空位">
  <img src="docs/aim-lane.png" width="31%" alt="收起城墙后将霜铃派往右路">
  <img src="docs/aim-full.png" width="31%" alt="右路已满，松手不消费">
</p>

按住底部「召唤」向上拖，预览下一名守卫、费用和去向。展开时拖到空位，收起时拖到左、中、右任一兵力条。收起时优先填该路前排，同排从左到右。目标没有免费增援位置、格内有人或晶石不足时会提示原因，不会替你换路。拖回按钮或拖到接收区外松开可取消。快捷键 Q 和普通点按仍然自动补位。

### 松手前预览

<p>
  <img src="docs/drop.png" width="31%" alt="满编拖动，预告合成四星并冲击中路">
  <img src="docs/drop-swap.png" width="31%" alt="拖到星级不同的守卫上，预告交换">
  <img src="docs/drop-effect.png" width="31%" alt="放下守卫后发射合成冲击">
</p>

拖动时看城墙上方的小窗，那里会显示合成后的星级、换位对象或落点。遇到首领预警或封锁时，能否打断或解封也会显示。移到城墙外放手可取消。也可以先点守卫，再点目的地。上图在指定星级和晶石的满编测试局中截取。

### 沙隙伏兵

<p>
  <img src="docs/rift-warning.png" width="31%" alt="左路沙隙预警与可封印落点">
  <img src="docs/rift-preview.png" width="31%" alt="把中路的荆棘拖向左路，在松手前预览">
  <img src="docs/rift-seal.png" width="31%" alt="合成二星，封印伏兵，获得十二枚晶石">
</p>

4-3 从第二波、4-4 和 4-5 从第一波出现沙隙，首领波除外。无尽长夜从第 16 波起，沙漠战区的普通波也会出现。每波一次。紫色路线亮起后的 **4.5 秒战斗时间** 内，拖动同种同星守卫，在这一路的任意位置合成。看准落点上的「封印」提示。成功可阻止增援并获得 12 晶石，错过会有 2 至 4 名伏兵从半途加入。2 倍速时实际反应时间减半，可随时切回 1 倍。

如果这一路没有合成对象，先移入一名守卫，再把同伴拖过去。只移动、换位或在其他路合成都无法封印。结果计入「战况 → 联动防线」。从 0.24 或更早版本续战时，这一局沿用旧规则，结束后再开新局生效。

## 模式与养成

| 入口 | 玩法 |
| --- | --- |
| 战役 | 云岸星桥、霜月冰峡、熔谷龙巢、曜沙古城各 5 关，共 60 星。每章的首关都能直接尝试。 |
| 星火誓约 | 已通关的每一关都能叠加 1 至 3 条规则，共 41 种组合。记录每关的最高重数，累计 60 枚印记。 |
| 星海远征 | 三个战区共九波，沿途从六座浮岛中选择航线，承担两波风险以获得补给、强化或宝藏。击破三位首领可解锁下一阶，最高 20 阶。 |
| 试炼 · 无尽长夜 | 每 5 波更换战区与首领。完成至少一波后可以在暂停界面主动撤离结算。 |
| 试炼 · 首领连战 | 连续击破三名首领。首领突破即失败，通关记录最快时间。 |
| 试炼 · 每日挑战 | 按 UTC 日期固定种子、阵容、英雄和规则，局外养成与补给不生效。 |
| 英雄与工坊 | 3 位英雄各 30 级、9 名守卫各 20 级、3 项研究、3 个天赋和 6 件遗物。可同时装备两件遗物。 |
| 星港集市 | 只使用游戏金币。每日礼盒、轮换折扣、出战补给、离线矿场与成就奖励。无联网和真实支付。 |

**启动和画面**　启动时会短暂显示三位英雄的开场插画，进入游戏后可在「设置 → 制作名单 → 开场原画」查看全图。战场和星盘分批载入。进入战斗未载完时，当前界面优先使用需要的贴图。移动系统发出低内存通知后，游戏释放闲置贴图缓存。

**战场反馈**　[战斗截图](docs/link-fx.png)中的伤害数字分布在各路敌人两侧。金色数字带 `!` 表示明显克制，`↓` 代表伤害受抵抗。城墙上的红色警示会标出即将被突破的路线。暂停后打开「战况」，或在结算页选择「查看战报」，可查阅有效伤害、强化、航线和每路突破次数。

失败后战报默认打开「失守分析」。点某一路查看造成损失最多的敌人和克制建议，重复点选恢复自动分析。突破与首领施法分开计入，城墙修复后仍能追踪此前的损失。常规结算后可以从这里调整阵容，再战时生效。旧版续战记录没有敌种明细，分析从升级后的续战波次计起。

**守卫联动**　编队右上角的「联动」显示当前草稿能触发的组合，缺少的守卫会标出来。对同一目标按下表的顺序命中即可触发，冷却 0.55 秒。露弥的霜月也能施加寒霜，希芙点亮日冕后能施加破甲。图鉴按出战阵容提示，战报按本局累计。

| 组合 | 起手 → 追击 | 效果 |
| --- | --- | --- |
| 碎冰 | 霜铃 → 铜锤 | 消耗寒霜，提高炮击伤害 |
| 毒爆 | 荆棘 → 烬火 | 消耗剧毒，引爆同路附近敌人 |
| 雷缚 | 霜铃 → 苍雷 | 消耗寒霜，短暂定身 |
| 穿甲 | 铜锤 → 青羽 | 追击破甲目标，造成暴击 |
| 逐影 | 夜鸦 → 逐光 | 追击标记目标，生命低于 35% 时追加伤害翻倍 |
| 蚀心 | 荆棘 → 夜鸦 | 追加毒伤，并将禁疗时间刷新至 2.5 秒 |
| 沸歌 | 烬火 → 潮歌 | 追加灼烧伤害，回复 2 点基础英雄能量 |
| 震潮 | 铜锤 → 潮歌 | 每个脆甲敌人仅触发一次，击退 9% 路程，首领改受重击 |

潮歌同时满足两种触发条件时优先发动震潮。旧存档的四种联动计数可直接带入。下方霜月冰峡和联动战报来自 Android 模拟器中的同一局，16 位守卫同时上阵。

<p>
  <img src="docs/links.png" width="31%" alt="临时编队时查看联动和缺少的守卫">
  <img src="docs/ice-combat.png" width="31%" alt="Android 模拟器实战，霜月冰峡第五波">
  <img src="docs/ice-report.png" width="31%" alt="同一局的实际联动战报">
</p>

本地存档为 `user://progress.json`。Windows 通常位于 `%APPDATA%\StarwickBastion`。每波开始保存，意外退出可从该波起点继续。升级前可自行备份整个存档目录，避免同时运行多份客户端。商店和每日挑战以本机时间为准。

## 测试与构建

在 Windows 上安装匹配的 Godot 导出模板，用 PowerShell 在仓库根目录执行以下命令。请把示例路径换成本机的 Godot 控制台程序。

```powershell
./tools/build.ps1 -Godot 'D:\Godot\Godot_v4.6.2-stable_win64_console.exe' -Stage Local
```

脚本自动导入、运行测试并生成 `builds/Local/Windows/StarwickBastion.exe` 和许可文件。EXE 内嵌 PCK。附加 `-Android` 会使用 Godot 编辑器中已配置的 JDK、Android SDK 和本机调试签名导出测试 APK，包含 arm64-v8a 与 x86_64。仓库不包含签名、构建产物或个人存档。

```sh
godot --headless --path game --script res://tests/rules.gd
godot --headless --path game --script res://tests/controls.gd
godot --headless --path game --script res://tests/storage.gd
godot --headless --path game --script res://tests/trials.gd
godot --headless --path game --script res://tests/checkpoint.gd
godot --headless --path game --script res://tests/defense.gd
godot --headless --path game --script res://tests/oaths.gd -- --simulate
godot --headless --path game --script res://tests/engravings.gd
godot --headless --path game --script res://tests/links.gd
godot --headless --path game --script res://tests/gallery.gd
godot --headless --path game --script res://tests/rampart.gd
godot --headless --path game --script res://tests/presentation.gd
godot --headless --path game --script res://tests/ambush.gd
godot --headless --path game --script res://tests/ambush.gd -- --simulate
godot --headless --path game --script res://tests/deployment.gd
godot --headless --path game --script res://tests/dispatch.gd
godot --headless --path game --script res://tests/construction.gd
godot --headless --path game --script res://tests/stretch.gd
godot --headless --path game --script res://tests/opening.gd
godot --headless --path game --script res://tests/relief.gd
godot --headless --path game --script res://tests/sight.gd
godot --headless --path game --script res://tests/viewport.gd
godot --headless --path game --script res://tests/tray.gd
godot --headless --path game --script res://tests/drill.gd
godot --headless --path game --script res://tests/stroke.gd
godot --headless --path game --script res://tests/plans.gd
godot --headless --path game --script res://tests/drill_cohort.gd
godot --headless --path game --script res://tests/cohort.gd
godot --headless --path game --script res://tests/cohort.gd -- --expanded
godot --headless --path game --script res://tests/oaths.gd -- --engraved
godot --headless --path game --script res://tests/voyage.gd -- --simulate
godot --headless --path game --script res://tests/stars.gd -- --balance --extended
godot --headless --path game --script res://tests/sunspire.gd -- --simulate
godot --headless --path game --script res://tests/lineup.gd -- --simulate
godot --headless --path game --script res://tests/lineup.gd -- --finale
godot --headless --path game --script res://tests/simulate.gd -- --campaign
godot --headless --path game --script res://tests/starting_cohort.gd
godot --path game --resolution 720x1280 --script res://tests/benchmark.gd
godot --path game --resolution 720x1280 --script res://tests/benchmark.gd -- --expanded
```

阵型册测试验证全部 4096 种形状的保存编码、翻转、预算、驻守和旧档兼容，覆盖切换界面、撤销、退款与存储失败。划线测试覆盖所有列高组合、三组几何尺寸、11 种触点密度、双向滑动、驻守下限、拖出取消和整步撤销。演练测试涵盖所有列高组合。演练对照脚本使用初始一队的三名英雄、四个场景、四档压力、四个整排人数和三种策略，共 576 局。策略分别为自动英雄技能、自动技能加反制、自动技能加反制和合成补员。

开局对照测试使用相同召唤、合成和选牌策略，在 20 关中对比双排、单排和守中单排。每组使用三位英雄和五个种子，共 900 局。数据只反映该自动操作策略。

性能测试在 36 个敌人同时在场的合成场景中运行。把 `--profile` 放在 `--` 后可临时关闭垂直同步和帧率上限。添加 `--expanded` 测 24 人，`--inspect` 测选中守卫的射程预览，`--folded` 测收起，`--light` 测低画质，`--no-effects` 用于排查特效开销。每次预热 30 帧再统计 360 帧。测试参数不会改变正常游戏的画质设置。

模拟脚本通过固定策略比较关卡，不能代表玩家胜率。压力测试需图形环境。已有 Windows 和 Android 虚拟设备验证。实体手机、iOS 和商店发行未验证。

## 编队与召唤

<p>
  <img src="docs/formation.png" width="31%" alt="队伍成员与首发布阵入口">
  <img src="docs/custom.png" width="31%" alt="开战前按己方阵容匹配敌人的伤害倍率">
  <img src="docs/contribution.png" width="31%" alt="六名出战守卫和英雄的伤害贡献">
</p>

主城点「编队」。一队保留原有阵容，二队预置重炮和寒霜，三队预置剧毒和火焰。点两名守卫可交换位置，切换队伍保留草稿。「启用」保存三队的改动并用当前队出战，点取消放弃草稿。首发有三名守卫，其中左侧第一人出场两次，站位可单独调整。下三名轮换守卫和首发三人共同组成召唤池，每组六次召唤六人各出现一次。候补不上场。备战界面显示当前阵容中对每种预告敌人的最高伤害倍率，实际输出还受射速、星级和状态影响。

| 守卫 | 特点 | 三星效果 |
| --- | --- | --- |
| 逐光 | 穿透主目标后方最近两名同路敌人 | 穿透伤害从 58% 提高到 82% |
| 潮歌 | 攻击时让上下左右的非琴师队友减少 0.14 秒冷却 | 每次减少 0.23 秒 |
| 夜鸦 | 给目标施加 2.4 秒紫色标记，守卫后续直接命中伤害提高 18% | 易伤提高到 28% |

旧存档自动保留训练等级、战役星数和续战时的英雄伤害。新守卫从 1 级开始，全部可免费编队。初始阵容可以在「编队 → 重置本队 → 启用」找回。

### 首发布阵

<p>
  <img src="docs/lean-preset.png" width="31%" alt="精简加守中，六个前排位置">
  <img src="docs/lean-begin.png" width="31%" alt="单排开局">
  <img src="docs/lean-shift.png" width="31%" alt="拖动时预览实际墙高和加速人数变化">
</p>

「精简」只保留前排和有人驻守的后排。上方小图显示实际列高，金色标记守卫，蓝灰色是空位。下方仍保留全部可选站位，把守卫放在后排加号上就能启用该格。切到「双排」开局保留全部 12 个位置。「撤销上一步」可以撤销选项切换。队伍之间的选择互相独立。

例如[这一组首发](docs/lean-buff.png)里，左路只有一排。中路的潮歌站在双排的前排，和左路的荆棘有一格高差，只能加速身后一人。把后排荆棘移到同路前排的右侧，三路变成单排，潮歌就能同时加速两侧的同伴。

<p>
  <img src="docs/line-touch.png" width="31%" alt="拖动潮歌，预览将获得支援的同伴">
  <img src="docs/line-near.png" width="31%" alt="潮歌在中间，左邻和后方队友都会加速">
  <img src="docs/line-gap.png" width="31%" alt="右路空缺提示">
</p>

选「编队 → 布阵」，可分别为三支队伍安排四名首发守卫。在十二个基础位置拖动，或先点守卫再点目的地。这里仅移动或交换，同种同星也不会合成。进入对局后再合成。

- 点「均衡、守左、守中、守右」快速试阵。守左、守中、守右会将同伴放在对应路线的前排，便于集中火力。也能左右翻转、撤销或自己拖动。上方显示各路人数，空缺的路线会亮红。潮歌周围受到加速的队友用青色连线标记。
- 「取消」放弃本次站位修改。「返回编队」保留草稿，可以继续编辑其他队伍。「启用」一次保存三队的阵容、站位与开局容量选项。切换守卫时，新人继承相应的首发位置。
- [开局示例](docs/line-start.png)中的提示箭头会跟随同伴实际位置。已保存的战斗沿用原来的阵地，每日挑战使用统一开局，其余新对局使用当前队的预设。

## 星火誓约

<p>
  <img src="docs/oaths.png" width="31%" alt="誓约选择">
  <img src="docs/sealed.png" width="31%" alt="封锁一路与双层甲壳">
  <img src="docs/tribute.png" width="31%" alt="取得三枚印记">
</p>

通关任意一关后，点主城的「誓约」。也可以在「战役」底部打开。切换到已通关的关卡，选 1 至 3 条规则，一重、二重、三重分别让敌人生命变为普通战役的 1.18、1.48、1.85 倍。每关最高 3 枚印记，首次挑战三重可直接拿满。只按新纪录补发印记及额外金币，普通战役的星级单独保存。

| 规则 | 挑战 | 对策 |
| --- | --- | --- |
| 铁甲 | 每组三名敌人中第二名获得两层甲壳 | 用铜锤直接击碎 |
| 暗锁 | 每波开始轮流封锁一路 6 秒 | 在该路合成即可提前解封 |
| 断援 | 五星前跨路支援伤害再减半 | 均衡安排各路火力 |
| 贫矿 | 每次召唤多消耗 3 晶石 | 选菲洛或带上星矿补给 |
| 暮蚀 | 战斗蓄能减少 40% | 开局能量加成仍完整生效 |
| 危城 | 每个突破者多扣 1 点城防 | 以寒霜和快速射击拦截冲锋 |

## 守卫刻印

从「工坊 → 守卫刻印」或「誓约 → 刻印」进入。每个刻印分三阶，依次花费 1、2、3 枚印记，随时可退阶或重置。点「保存刻印」后从下一局生效，取消会放弃所有草稿。每日挑战不带入刻印。战场与贡献战报的小青色菱形代表刻印等级。

| 守卫 | 刻印效果 | 一阶 / 二阶 / 三阶 |
| --- | --- | --- |
| 青羽 | 每四击额外追加一箭 | 原攻击的 30% / 50% / 70% |
| 烬火 | 提升持续灼烧伤害 | 15% / 30% / 45% |
| 霜铃 | 延长减速 | 0.25 / 0.50 / 0.75 秒 |
| 苍雷 | 提升弹射伤害 | 10% / 20% / 30% |
| 铜锤 | 延长破甲 | 0.4 / 0.8 / 1.2 秒 |
| 荆棘 | 加强毒伤和毒爆中的毒素伤害 | 15% / 30% / 45% |
| 逐光 | 提高穿透的追加伤害 | 10% / 20% / 30% |
| 潮歌 | 额外缩短邻格队友冷却 | 0.02 / 0.04 / 0.06 秒 |
| 夜鸦 | 延长标记 | 0.4 / 0.8 / 1.2 秒 |
| 城心 | 从第二波起额外补充晶石 | 每波 1 / 2 / 3 枚 |

## 曜沙古城

从主城点击关卡左边的箭头即可从第一章切换至第四章。**铜锤**可以破除砂甲虫的双层护壳，**霜铃**让流沙狐失去中途突进机会，**荆棘**使中毒的鸣砂祭司无法为周围敌人加速。日蚀狮王会伤害城墙并召来两只砂甲虫，最后一关务必守住城门。无尽长夜的第 16 到 20 波同样经过这片沙漠。

## 英雄星盘

<p>
  <img src="docs/skill.png" width="31%" alt="希芙的破晓光刃">
  <img src="docs/frost.png" width="31%" alt="露弥的霜月冰晶">
  <img src="docs/drive.png" width="31%" alt="菲洛的超载齿轮">
</p>

选择「英雄 → 星盘与升级」。每位英雄在 3、10、20 级各开放一组专精，每组有两种选择，能在局外免费切换。三位英雄分别保存配法。开启星盘后进入战斗，暂停页的「战况 → 本局强化」可核对已生效的星位。

| 英雄 | 3 级 | 10 级 | 20 级 |
| --- | --- | --- | --- |
| 希芙 | 恢复城防或加强对首领的破晓伤害 | 强化前段或近城攻击 | 打断反击或全场破甲 |
| 露弥 | 延长冻结或增强霜月伤害 | 加强减速或增加对受寒者的伤害 | 联动削血或击退受寒者蓄能 |
| 菲洛 | 施法补充晶石或加强合成冲击 | 降低后期召唤消耗或提高超载输出 | 随合成叠加攻击或每 6 次召唤获得一个二星 |

## 星海远征

<p>
  <img src="docs/voyage.png" width="31%" alt="星海远征航图">
  <img src="docs/route.png" width="31%" alt="选择航线与战斗威胁">
  <img src="docs/defense.png" width="31%" alt="各路损失和针对性调整建议">
</p>

每个战区的第一波结束后选择航线，第二波结束后选择本局赐福，第三波必须拦下首领。阵容和城防连续保留九波。航图中的三座城可以点按，提前查看首领和配队建议。

| 航线 | 收益 | 下两波威胁 |
| --- | --- | --- |
| 翡翠泉 | 城防上限增加 2，修复 5 点 | 每波增援 3 只疾狼 |
| 星银矿 | 获得 36 晶石 | 每波增援 2 名铁卫 |
| 月轮塔 | 能量补满，本局击杀蓄能增加 35% | 每波增援 2 名骨医 |
| 熔心炉 | 本局守卫攻击伤害增加 16% | 敌军生命提高 25% |
| 风暴哨 | 本局守卫攻速提高 18% | 敌军速度提高 20% |
| 宝藏湾 | 击破本区首领奖励 100 额外金币 | 每波增援铁卫、夜翼、骨医和冰像 |

## 参与开发

- 查看[更新记录](CHANGELOG.md)、[游戏设计提示词](docs/game-brief.md)和[美术记录](docs/art-direction.md)。反馈问题请附版本、系统、分辨率、复现步骤和预期结果，请移除个人信息。
- `game/core` 负责固定步长战斗、数值与存档，`game/ui` 负责绘制、特效和交互，`game/tests` 包含机制、操作、存储、模拟与截图用例。
- 项目代码、自制音频与原创图像采用 [MIT](LICENSE)。人物与场景插画由内置 ImageGen 生成。星章、受击数字和光效用 Godot、SVG 等绘制。
- [Starwick SC](game/fonts) 是 Noto Sans SC 的中文子集，遵循 [SIL OFL 1.1](game/credits/OFL.txt)。用 `tools/font.py` 和 Noto Sans SC 可变字体重建，依赖 fontTools。
- [score.py](tools/score.py) 使用 Python、NumPy 和 SoundFile 合成原创音乐和音效。可加 `--weapons` 仅生成八种武器的音色，或用 `--vanguard` 仅生成逐光、潮歌、夜鸦的音色。`--heroes` 仅生成三位英雄的技能音色。
- [Godot 引擎许可](game/credits/Godot.txt) 与 [第三方声明](game/credits/Godot-third-party.txt) 随附。
