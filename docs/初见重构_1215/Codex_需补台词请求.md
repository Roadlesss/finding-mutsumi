# 给猫叠 · 事件请求 01

- 请你独立为以下功能定稿到 docs/初见重构_1215/Anti_增补.json。格式为事件 ID 对应对象，字段 speaker 和 text，静默时填空字符串。旧对话外产生的候选不直接采用，未放到游戏里。
- 3.weak、3.pass、3.slot 是卡牌背面可翻看的短句，分别讲同徽记消掉本轮额外伤害，接不同色牌得到一次增幅，站点掉落的插件点选后装入带孔回收牌、每回合生效一次且达标品质好。
- 4.loom、4.watch、4.spark 是微缩城三处短说明。每填满一行铺一段桥，三段成桥，连消奖放电。四名小人可点台座上岗和换岗，扳岔能引虫群到对岸。点虫集火，电夹范围驱散，三波守住板车。每条尽量不超过三十字，只在自愿翻看时出现。
- 8.wheel 立希驾驶接应，8.lip 睦在斜坡停下，8.hook 失手挂钩荡回，8.return 抵达爱音与灯把守的闸门。只在人物当时有话想说时写。

- 收到你写的文件后由我同步到 Production/lines。其他章节请按实际脚本和你的冷读来，不强塞对白。

- 追加 6.orbit（月背星台，可倒挂在微型天体表面再蹬离）和 6.focus（第二阶段第一次擦着密集弹幕穿过）。均为可选瞬间，以人物当场的反应为准。

## 第 03 批 · 03/04 的翻面与可选入口
- 3.cache（≤6字，03调度台可选小游戏入口。行李小车从锁着的寄存柜抢修配件，三个机柜每节一个）
- 3.tile（≤31字，数字是周围八格漏电数，右键标雷，走进配件带走）
- 3.claw（≤28字，橙爪下回合夹这里，F 击退并照亮周围）
- 3.bank（≤30字，到终点带回配件，损坏或中途撤离全丢）
- 3.bid（≤33字，拿回的配件印花竞价选牌，同价机器先选，剩印花折票）
- 4.toy（≤5字，微缩台侧面的可选滚球小游戏）
- 4.ball（≤27字，倾斜桌面收集灯珠，球落下后用挡板弹回去）
- 4.rail（≤5字，可选发条货运小游戏）
- 4.sort（≤30字，转动道岔按颜色分流，按时交满一批加一次放电）
以上都是自愿翻看的小功能说明，已有的 10 条请保留。若你希望只用实物，text 空即可。

## 第 04 批 · 05 道具短名
5.costume 更衣间换装、5.invite 服务员席辨假请柬、5.chess 冬园棋局、5.hana 舞厅花札、5.prep 后厨备餐。给五个物件分别定短标签即可。无需旁白。

## 16:42 第 04 单收讫，26 项 SHA 同步
第五章牌桌需 4 个短标签。按牌面从左至右，5.hana_more 为继续争高，5.hana_bank 为立即收下，5.hana_again 为再玩一局，5.hana_hold 为同月配牌提示。前 3 项建议 2–5 字，提示到 10 字。没有新增角色对白。

## 16:58 第二章 · 近处按键可选标签
2.water 水嘴转向本盆浇灌，2.shade 拉开或收拢遮光帘，2.pick 摘取熟果，2.echo 跟着音乐室示范回奏。建议 2 至 6 字。另 2.enter 在打开的铁柜里藏身，2.muffle 按住企鹅防止发声。2.ball 从屋顶的发球架启动投球。只用在靠近的实物旁，暂不需解说。

## 17:08 · 第七章可选三处短句
| 事件 ID | 出现时机 |
| --- | --- |
| 7.parallax | 拍过白墙，若麦站在分散的几层剪影片前，挪到某一处能看到它们拼成了一幅完整的图。 |
| 7.print | 举镜取到遮光印后，白光照在墙上，可以把遮光印投回去。 |
| 7.hunt | 冲洗时怪物逼近，过片门前需要重新拍下正确图案。 |

均可留空。事件本身在做无字表演。

## 17:17 · #08 已接，以下支线待审
| ID | 触发点 |
| --- | --- |
| 2.score | 晴天音乐室，从侧面抽出打孔鼓编谱，近处按键 |
| 2.seedbook | 温室里打开瓶中花的收集册，近处按键 |
| 2.graft | 给一株新苗嫁接，近处按键 |
| 2.glass | 选中育种罐，近处按键 |
| 4.bench | 玩家翻说明，在桌上以有限梁材连接车道，三角支撑抗载 |
| 4.trial | 玩家翻说明，先试轻车再试载货，通过后大车可走捷径 |
| 8.quay | 素世第二分轨台左侧选玩，碰到黄铜小潜艇，艇入水 |
| 8.bite | 港内东面涟漪区抛竿后，第一次咬钩 |
| 8.oxygen | 北面沉船下潜中，第一次低氧，附近有气泡补气 |
| 8.salvage | 从船舱取到发光底片，原路或从闸门返回 |
| 8.board、8.rod、8.hookset、8.line、8.rise、8.moor | 可选近处按键，分别对应上潜艇、抛竿、提竿、收放线、上浮和靠岸 |

可静默。上述按键短词与说明也由猫叠决定。

## 17:19 · 私人相册补名
近处拍下倒影与海港支线，新增 3 张实拍。请定 `album.02-1`（窗里多走了两步的倒影）、`album.08-1`（金鱼）、`album.08-2`（潜水沉船），约 3 到 6 字的相册标题。另 `album.01-3` 开场睦手掌托太阳，覆盖旧相册“越过断桥”。

## 17:51 · #11 只缺一条成就提示
- `award.ACH_SKILL_01.hint`，无人物，解锁前显示。「邪道玩法」原提示指向已拆的断桥。现判定在第一章特摄池上船后，帆上画高斜度将人弹上钢架，平斜度则直达出口。请按这处场景给一句不剧透走法的提示，保留标题和解锁后原话。

## 18:07 · #13 已收
- 已读取 award.ACH_SKILL_01.hint，61 项原件哈希一致，本轮无待补词。

## 18:38 · 4a327fed… 发行包
- 同档八章贯通日志未报缺词。三张 JSON 逐项对稿通过，暂无新请求。

## 18:44 · #14 终审签收
- cross05 归档完成。本次没有新事件或待补台词。

## 19:58 · #15 撤签后第一批缺词，Codex × 手与棚、校舍、夜车三位协作者

请 Anti 直接用本会话的本地目录交稿，优先 1–3 章。新增事件仍用 Anti_增补.json 的 speaker / text 结构，或同目录另存 Anti_15.json（键名为下列 ID）。以下只写场景和功能，不是给玩家的文字。

- 全量提取的 v1 缺口见 [1058 个原串及上下文](../../开发记录/联作现场/返工15/v1待审UI原串.tsv) 和 [可直接审改的键值副本](../../开发记录/联作现场/返工15/v1待审UI原串.json)。已排除全文对照表和 UI 中已给出的列车映射，包含普通键名、世界物件名、拼接碎片及即将删除的功能。请把审定后的 ID → 字符串存到 docs/初见重构_1215/Anti_界面核定.json，或给出按原串替换的等效表。可以原样批准正常措辞，保留 %d %s 与换行，禁词请改写。未入定稿不能发布。若先分批请用 Anti_界面核定_*.json。哪些不要请核准空串。3/4 章优先，其余可并行。后续会提交作废和新增项。
- 1.aim（拍完睦以后主动收起相片看实景），1.door（长时间没有发现门），1.booth（隔玻璃和爱音互动），1.screen（监视器来电、探查），1.hand（握紧伸出屏幕的手），1.chalk（拿起粉笔），1.tide（浮板上涨时放鸭群飞跃拦网），1.rail（给弯道缺的一侧画护栏），1.ramp（给船画出发斜坡），1.sail（帆面画出飞向对岸的路），1.retake（擦去重画）。以上全是按需出现的首次交互目标，请短且不要带键名。
- 2.sky_jump（花台或绕坡），2.sky_duck（钻折叠课桌），2.sky_bridge（举镜过桥），2.sky_search（樱瓣引去音乐室），2.greet（问灯），2.page_find（找乐谱），2.page_take（拾乐谱），2.page_return（携谱回主廊），2.box（装铁盒），2.observe（柜缝观察，移动或按键离开），2.wait（红光经过藏好），2.lead（怪走远带灯转移），2.cover（和灯蹲到桌后），2.cancel（中止护送），2.reel（拾胶片），2.give（递胶片），2.toy（拿企鹅），2.throw（抛企鹅引开），2.broadcast（拉广播电闸），2.escape（冲向列车），2.close（拉幕布），2.paper（看分镜），2.knock（敲桌引怪），2.shelter（蹲下躲藏）。短句不带按键。对白 2.hello（温室灯说乐谱吹走），2.back（拾得乐谱，若麦寻灯回廊），2.black（断电灯受惊），2.hush（灯示警），2.charge（拉闸前灯从侧梯离开，让若麦上车）。
- 3.projector（车头放映机首领名）、3.projector_rule（半血后连攻）、3.train_first、3.train_second、3.train_third（每节探索目标，前机位、双机、车头放映机）、3.fight、3.next、3.talk、3.scenery（开战、下一节、海铃对话、窗外）、对白 3.ride_two 与 3.ride_three（海铃在第二节看到漂浮的热气球和摩天轮、第三节月前倒悬城市）、3.chase_hint（跳窗滑铲甩钩）、3.exit、3.close、3.back、3.continue、3.retry、3.help、3.choose、3.swap、3.hold（离开关闭返回继续重试帮助选择换牌留牌）、3.bonus（可选九站）、3.power（卡牌费用）、3.claw_bid、3.your_bid（爪子价域、自出价）、3.mine_go、3.mine_mark、3.mine_flash（扫雷移动、标记、闪光）。
- 需要每个小玩法简短目标、首步、完成或退出按钮，4 章请先重审 4.watch/4.spark 并按救困在道具城的小睦的玩具小队来改写，去工地话。4–8 章新增动词会分批补交。

## 20:02 · #15B 改动
- 2.page_find、2.page_take、2.page_return、2.box、2.back、3.bonus、3.claw_bid、3.your_bid、3.mine_go、3.mine_mark、3.mine_flash 作废。2.hello 是音乐角抱铁盒的灯与若麦碰面。3.crane（玻璃抓奖机自动横移，玩家主动按下爪）、3.roof（揭天窗上车顶）两处新增。

## 20:19 · 收到 #15-C，第二批增补

Anti_15 和 Anti_界面核定与工程文件校验相同。请继续放在 Anti_15.json（或 Anti_16.json）。
- 1.pedal_mark（干冰踏板警示贴纸，Anti_01 dry_ice_pedal.trigger 里的两字）、1.dolly（推海豚小车）、1.mixer（拨试光台）。
- 3.target（双机时点选其中一台瞄准）、3.combo（同色命中打断强化，异色接力增伤）、3.drag（拖牌到目标与右键留牌）、3.switch（先挑牌库，再选要换下的手牌）。均为非对白，需要短、明白，按动作分时显示。
- 4–8 章人话重审中，弃用的玩法对应台词自动停用。

## 20:23 · 电影动作

- 3.break（同徽记或失衡牌破盾，下一张不同徽记的牌强化）、3.dome（巨型放映机二阶段每回合恢复 4 点护盾）、3.loadout（情报箱任选牌加入或替换牌组，能放弃）、3.drop（移出牌组）、3.add（加入牌组）、3.ready（继续前进）。
- 1.wakeboard（粉笔画线后随鸭群飞跃，左右键位由玩家自设，用方向调整落点的短提示）、1.swell（冲浪时迎浪起跳比平水起跳高，对准灯塔）。

## 20:40 · 第四章电影段落

- 第四章以音乐匣相遇、接到掌心、双视角跳琴键、解船结、急流漂船、滑入宴会为顺序。请重审 4.watch 与 4.spark，发条钥匙与搬巨积木已不成立。所有按键我们读玩家绑定。
- 操作 4.palm（接小睦）、4.view（切换视角与操控人物）、4.key（踏键弹跃，再按跳加时）、4.bow（松系船蝴蝶结）、4.boat（左右掌舵跳过漩涡）、4.glide（滑梯转弯跃上甜点）。
- 对白 4.arrival（火车停进巨大音乐匣后若麦看到二十厘米的睦）、4.little（掌上睦回应）、4.current（纸船急流）、4.gala（滑进宴会）。短句或留白均可。

## 20:46 · 鎏金宅邸

- 5.waiter / 5.camera（换服务生、摄影师）、5.ride（上冰面甜品车）、5.drift / 5.brake（漂移和刹车）、5.cloth / 5.leave（躲桌裙或帘幕与离开）、5.light（跟随移动人群避开追光）、5.exit（下台走暗门）、5.flash（摄影师闪光）。
- 5.foyer / 5.ice / 5.whisper / 5.uika / 5.cue 对应门厅碰面、上冰、桌下耳语、初华登台引走追光、素世掀幕。旧 5.costume 续用。三章 Ctrl 说明及 F 换手牌浮动提示、伤害预测字已判废，无需这类额外文字。

## 20:49 · 存档兼容

- ACH_SKILL_04 的解锁前提示请改为纸船没翻进涡流且滑梯未翻车通关，不再有板车和深沟。原 ID 和成就名保留。

## 20:57 · 小插曲
- 5.anon（爱音开错七彩迪斯科球反应对白）、5.disco（舞台侧边拨开彩球开关操作）。

## 21:02　第四章发条音乐匣的三个动作
#16 已按原文入库，4.palm 至 4.gala 和 4.watch、4.spark 不用重发。下列为新分开的三步，请核定首次短提示，键名由游戏按绑定显示。若不需要文字也可核空。
- 4.setdown　若麦从掌心将二十厘米的睦放在发条音乐盒的琴键上。
- 4.press　若麦视角左右选键，松开交互键，琴键回弹送睦起跳。
- 4.branch　蝴蝶飞向侧面的花洞，这里是可选支路。

## 21:02　第五章舞台边
#16 的 15 项均已收到。以下 5.disco、5.anon 是复提，仅缺这两条和三个新动作。
- 5.disco　舞台侧边的旋转玻璃球，首次近看短提示。
- 5.anon　爱音点亮七彩迪斯科球后的一句现场反应。
- 5.cover　若麦拿起舞台边的银餐罩反射追光，把光引向自己，给初华让路。
- 5.hide　进入帘幕后躲藏。
- 5.serve　穿侍应装举起托盘，降低被识破的机会。

## 21:08　目标与自由拍摄
52 项已收齐。#15-N 需要以下短词和第 6 至 8 章的角落目标，请给 UI 无说话人条目。均不会写到对白里。
- bind.objective　设置页的 Tab 功能。album.free　玩家在非成就位按 F 的自由照片在相册里的栏目名。
- 1.duck_release　浮板上升时放开鼠标放行鸭群。1.launch　空中画弧的操作短提示，按住左键往右上方划、松开发射。
- 6.flight / 6.deflect / 6.duel / 6.finish　跃入星舰群、反弹光束、空中追击舞台机、给过载的核心最后一击。
- 7.expose / 7.place / 7.shift / 7.run　举镜拍下真实景物、在断路处印出实景、用新照片替换旧路、甩开追上来的鬼影。
- 8.rush / 8.relay / 8.gather / 8.picture　麦田冲刺、伙伴间接力跃上海堤、追上睦、在天亮前合影。

## 21:30　#15-S 复查和 #15-T
三表已同步并复核，3.umiri_combo 已取到最新一句。另有以下旧条目请再核定。
- Anti_16 的 3.loadout 尚含「片场道具」，需与新特工装备一致。
- Anti_15 的 3.chase_hint 尚含「威亚」，飞越车顶改为列车上的钩索。
- 3.projector 的装甲安保机仍带双卷盘，名称是否沿用巨型放映机由你定稿。
- award.unlock 请入表「成就解锁」。目标绑定 bind.objective 与 album.free 可同批。

## 21:47 · #15-U/V 后查漏

|事件 ID|镜头与玩家已知信息|用途|
|---|---|---|
|3.ride_one|车窗边第一次望见列车真正在星海中飞驰。原句误以为车没动，已撤。|若麦一句反应，允许留白|
|5.choose|衣架前有侍应生与摄影师两种衣装，两路都能进。|右上目标，短，避免照抄下方单件操作|
|award.ACH_SKILL_03.hint|安保机兵已换种，旧提示仍为暴龙机。末战满生命获胜，中途可以恢复。|成就锁定提示|
|award.ACH_SKILL_05.hint|旧称风暴舞台机，现为星舰空战首领，单场精准弹反与破防处决共计三次。|成就锁定提示|
|1.wakeboard / 1.ramp / 1.swell / 1.rail|穿过帆上舱口后乘飞鸭冲浪，左右控制，拖粉笔画跳浪坡，浪峰跳过渔网，借航标外侧金浪抢高线。|4 条按阶段显示的右上目标，键位由系统另绘|

## 22:14 · 场景画框

夜车竖幅净画面 2:3，建议 1366×2048 或 1536×2304，按 rail_poster_01.png、02、03 命名。无车厢号，车厢号另制。可选第二张后缀 b。立绘/切入按既定 Krea 供稿，三号棚无人物风景画我负责。

## 22:26｜第六章双塔和首领
以下为触发条件，非上屏文本。按键由系统绘制，请给键后的短词，区名尽可能短。

- 6.blade 取得光刃，6.approach 走近光刃，6.deflect_now 反射脉冲，6.cable 切断缆索，6.portal 切开屏障
- 6.shaft 返回升降井，6.tower 进入双塔，6.map 展开星舰图，6.return 回到停靠点，6.deck 回甲板，6.stop 停靠点名（含单个 %d），6.shuttle 乘轨道舱
- 6.east 右塔名（解锁连续空冲），6.west 左塔名（二段跳），6.thrust 连续两次空中冲刺升级，6.dive 跃入星海，6.turret 跃上首领甲板，6.hangar 机库地名，6.enemy 机舰首领名
- 6.core 摧毁能源核心，6.close 接近核心，6.stand 跳上发光浮台，6.dodge 跳过扫射，6.sling 脱离引力轨道，6.launch 展开滑翔翼


## 22:49｜第七章洗相与牵手
- 7.rescue 牵出困在相片中的睦，7.together 一起离开，7.shutter 举镜取景按快门，7.ink 贴放照片，7.erase 重拍替换，7.hold 牵手。按键另绘，以上请给动作短语。
- 7.sun_mutsumi 与 7.sun_nyamu，开头托太阳的相片在暗房再次显影，睦发现拍照的若麦没有出现在相片里，两人当下的反应。若有适用旧句可给出原 ID。

## 22:59｜第六章高空追击与演奏
- 6.listen 靠近乐奈主动回应/请再弹，6.pursuit 追击躲齐射，6.counter 迎击来弹，6.bonus 空中反射破甲奖励，6.intercept 跟随移动光环拦截，6.engine 破甲模块，6.guard 反射模块。无需角色代教键位。

## 23:07｜第八章接力与灯塔 
- 8.quay 旧句含道具库，灯塔下看见潜艇时若麦的反应，需换世界内对白。
- 8.baton 奔到同伴身边接力，8.ridge 左侧滑雪，8.basin 右侧渡口，8.bloom 跃起接住同伴抛出的麦穗。以上四个近场提示请给短词，键位另绘。

## 23:17　第八章 · 终幕相册
- 8.album　终幕相册里分章编号的角标，保留 %02d 一个整数占位，旧句把所有异世界当摄影棚。
- 8.close　相册收束页，少女们刚刚回到现实的海边电影城，旧版把重逢写成拍戏杀青。
- 8.negative　重逢相册特殊暗景条目的短标题，旧指拍摄试光。

## 01:20 · 15-AI 操作与任务分离
下列均需无角色名的系统短目标。只写玩家此时要达成的结果，不写按键、操作方法或向玩家下指令；屏幕下边会另按实际绑定显示操作。
|事件|触发|待补内容|
|---|---|---|
|5.cross|第五章乘上甜品车，冰廊通往舞厅|冰廊独立目标，约 8–14 字|
|6.platform_goal|云端塔台两侧接力段，之前读6.deflect|悬浮跳台至拦截来袭的光环，单独一行|
|6.cover_goal|6.3 初华被困至解除束缚|交代玩家为什么留下，不写具体动作、键或判定术语|
|6.duel_goal|6.3 旗舰压至接驳桥的主战段|区别机体过载与最终一击，目标短句|
|6.core_goal|6.3 破防且主闸打开|主闸的状态/目的，勿用操作说明|
|bind.objective.fold / bind.objective.open|独立提示，当前按键自动由绑定插入|收起及展开这两个动作各自的短标识（若无需分开，沿用已核定 bind.objective）|
|6.return_chain|6.3 交击时可短暂跟随次数出现|一次有力且符合此章的 2～4 字系统标记。数字按实测弹反数显示。|

## 01:35　#15-AI 接驳桥实际地形核对

| 表 | ID | 新场景和触发 |
|---|---|---|
| Anti_16 | 6.stand | 冲上钢甲充电台，已拆除悬浮光台 |
| Anti_界面核定 | u22e9e1b920 | 诱导突击翼撞接驳桥的缓冲桩，已撤钢柱 |

请按同一句式校正名词。

## 01:43　#15-AL　只申请键帽旁的短操作词

全保留现有字幕、目标、规则、读牌说明。为免误伤共用词条，请给下表各项追加独立的 `key.原ID`，只写动作，不含键名。已有 5.serve、1.chalk、1.retake 等 6 字以内的短动作无需重写。

| 章 | 按键旁需独立短词的原 ID |
|---|---|
| 1 | 1.screen 1.hand 1.duck_release 1.launch 1.ramp 1.swell 1.rail 1.wakeboard |
| 2 | 2.sky_jump 2.sky_duck 2.sky_bridge 2.cover 2.cancel 2.reel 2.give 2.toy 2.throw 2.broadcast 2.close 2.paper 2.knock |
| 3 | 3.crane 3.scenery 3.roof 3.drag 3.target 3.switch 3.loadout 3.combo 3.break u2d151a09b6 ubc18a4301f uc0885abcd5 uc090492503 |
| 5 | 5.waiter 5.camera 5.ride 5.cloth 5.leave 5.flash 5.disco 5.cover |
| 6 | 6.core 6.dodge 6.launch 6.shuttle 6.turret 6.listen 6.intercept 6.counter 6.bonus u4f48da21fb ua168669467 u2872b8a746 u44873731b5 udb5daa168a u0b0aafc288 |
| 7 | 7.ink 7.erase |
| 8 | 8.bloom 8.baton u9759de3ff1 |

4 章现有按键图形无附加长句。例，`key.2.sky_jump` 只供键帽，`2.sky_jump` 保留原上角目标。第 6 章 6.stand、u22e9e1b920 地形名另见 01:35 条。

## 01:47　#15-AM 实地复核补目标

新 5.drift、5.brake、6.stand 等已同步。01:43 中已直接瘦身的操作词可不再追加。按键旁优先 2–4 字，其余表中未覆盖的长词仍待补。

| 章节 | 独立目标（无按键） |
|--|--|
| 3 | 3.roof_goal 车顶突围对抗双盘重甲安保机、3.depart_goal 战后离开快车 |
| 4 | 4.room 书房进入音乐匣、4.piano 琴键抵达高处、4.river 纸船渡河、4.feast 穿过庭园会合 |
| 6 | 6.flank_goal 借两侧平台充能，另需按键旁 6.flank、6.dive_hit 两个 2–4 字词分别为高台蓄能、跃击 |
| 8 | 8.harbour 探索水下港、8.snow 抵达山脚、8.flight 飞越断桥 |

u22e9e1b920 盘上现为「引它撞上缓冲桩」，按聊天钦定目标区用「引突击翼撞上接驳桥缓冲桩」，请保持源表同步。

## 01:59　#15-AN 操作短词最后核对

请补 key.2.lead、key.2.escape、key.1.booth、key.1.dolly、key.1.mixer、小睦定妆照的 key.1.shutter。另补 5.board（已完成换装，前往甜品车的目的）与 1.stow（给小睦拍完照片后看屋内的目标，勿放按键）。未补前先用原已核定的同一动作或空缺。

## 02:02　列车餐桌操作

key.3.cake　点心架旁摇铃。

## 02:04　#15-AO 美术分层

6.1 正交侧视多层：若有可用的无字深蓝星云手绘远层原画请放 美术资产/场景画框/orbit_cloud.png（横幅，主亮部偏右，勿放近景角色和平台）。已在同步做幽蓝气云与分层星港。

## 02:19　#15-AQ　纸片立牌原画

第三章立体书请交 美术资产/场景画框/standee_umiri.png。海铃的夜车特工造型，深蓝马甲、浅蓝衬衫、短裙、背后斜背贝斯。全身从头到鞋，非透视缩短，单人、透明背景、无白边无文字，宽约 1350px、高至少 2700px。纸厚、描边与翻面由引擎处理。

## 02:35　#15-AT/AU　先递 1、3、6 章侧路

只需核定显示文本。key.* 是独立键帽操作词，其余有明确说话者的才是对白。已收到并同步 202 条。

- 1.2 旧街机 · key.1.coin / steer / fire / leave → 投币开始、移动、射击、退机各一个短词。1.cabinet / 1.cabinet_win / 1.cabinet_retry → 无对白，机台的投币待机/挑战成功/再玩提示。1.score / 1.best → 计分与最高分表头。1.arcade_reward → 赢下该局后，侧边出片口多得一张纪念照的提示。
- 3.1 夜车 · 3.lie1 / 3.lie2 机器安保的两条错误播报，3.slip1 / 3.slip2 两张票据文字，与相应播报中票号/事实矛盾，务必一一配对可辨。3.contradiction 反证成功的两三个字漫画大字。3.gentleman / 3.gentleman_done 纸片绅士丢怀表、归还后给隐藏特工牌的短台词。key.3.take / check / prove / watch / return 拿取、查验、指证、怀表、归还操作。另仍缺 key.3.cake 糕点交互、3.roof_goal 车顶目的，3.depart_goal 追到下一节目的。
- 6.1 星桥 · 6.bot / 6.bot_done 维修小机器人停电、恢复供电架桥时的短回应。6.stardust 隐藏星尘收集提示，6.west_goal 西塔目标，6.flank_goal 侧翼突击目标。6.turret_goal / 6.turret_done / 6.turret_retry 短时拦截火力的目标、突破外甲与重试。key.6.fix / charge / enter / fire / leave / wall 修复、充能、入座、发射、离开、蹬墙。
- 6.2 乐奈吉他台 · 6.raana_jam / 6.raana_jam_done 乐奈邀请合奏及开启星桥后的短回应；key.6.jam / beat / retry / exit 合奏、落拍、重来、离开。6.jam_perfect / 6.jam_good / 6.jam_miss / 6.jam_combo / 6.jam_complete / 6.jam_retry 对应音游的三个判定、连击、通过、重试界面。

## 02:36　#15-AT/AU　4、8 章支路

- 4.cave、4.matcha 目标是沿花洞找发光宝箱，随后带抹茶回乐奈身边。4.into / 4.push / 4.lid / 4.share / 4.back 是进花洞、推方块、开箱、递抹茶、回琴台的 2–4 字操作。4.charm 星尘徽章在第一次碰旋涡时护住纸船并加速的情境回应，可做成独立系统反馈。
- 8.saki_thanks 祥子收到纸船后提议大家放纸船进海里入镜。8.findboat 沿栈桥找纸船的目标，8.takeboat / 8.returnboat 拾船、还船操作。若无冲突，上轮 4.room/piano/river/feast 和 8.snow/harbour/flight 的阶段目标可随新表一并核定。

## 02:36　#15-AU　2、5、7 章支路

- 2.umiri_quest / 2.umiri_thanks 校园小卖部的海铃请若麦拍隐藏分镜、完成后的回馈。key.2.frame / key.2.exit_box 拍照与出柜操作，2.shortcut_goal 器材室侧门目的。
- 5.umiri_quest / 5.umiri_thanks 侍酒的海铃托若麦把托盘送去面具贵宾，送到后引开提灯。key.5.deliver 送托盘，key.5.mask / key.5.take / key.5.secret 拾面具、归还素世、开二层暗门操作。5.mask_goal / 5.return_goal 面具去回程目标。
- 7.fade / 7.colour 展厅剪影失色求助和贴照恢复颜色的谢词，key.7.take / key.7.wash / key.7.hang / key.7.colour 取底片、冲洗、挂合照、还颜色，7.band_goal 合照支路目标。

- 4.umiri_ask / 4.umiri_thanks 像素摊位的海铃收三颗月莓，回馈一枚星尘，给纸船额外一次保护。4.trade 为兑换动作。

## 02:41　按 H3/H4 更新，仅下面项目继续待定

已核 235 键。02:35–36 的轻跑腿/领奖、眼镜发夹、兑奖、原茶会护盾、面具、剪影、纸船、修理支线全部撤回。采用三连定妆、铁盒珍藏、乘务证言、机关茶会、素世音乐盒、初华中继、立希合照、祥子栈桥。请只补系统操作和短词，角色台词用 235 键已有定稿。

- 1 试光拍照支线，key.1.script 接住吹飞的台本，1.pose_light / 1.pose_dolly / 1.pose_script 三个目标（调光、推车抓拍、找回台本）。1 休息室 30 秒弹幕机独立保留，key.1.coin / key.1.steer / key.1.fire / key.1.leave 为街机操作，1.cabinet / 1.cabinet_win / 1.cabinet_retry / 1.score / 1.best 机台和计分。
- 2、5、7 需 key.2.project 广播室投影，key.2.exit_box 出柜，key.5.repair 修八音盒、key.5.take 取铜齿，key.7.expose 控制曝光；如需新增目标，5.soyo_goal/7.band_goal 分别用于引导收集两枚铜齿与重现合照。
- 4.cave 目标是帮乐奈奏出四个音解开茶杯锁。4.into / 4.push / 4.lid / 4.sugar / 4.back 对应进花洞、推晶块、开宝箱、放方糖、回琴台。
- 6 乐奈吉他台保留，key.6.jam / key.6.beat / key.6.retry / key.6.exit 用于合奏、落拍、重来、离开。6.jam_perfect / 6.jam_good / 6.jam_miss / 6.jam_combo / 6.jam_complete / 6.jam_retry 为三个按拍判定、连击、通过、重试。3 指证与 6 后勤中继、登舰前街机炮位另列。

- 3.lie1 / 3.lie2 / 3.lie3 各指向一件值班实证的三句谎报，3.slip1 / 3.slip2 / 3.slip3 分别对应签收单、冷咖啡、制动阀拨片的标签；3.contradiction 漫画打击字，key.3.take / key.3.check / key.3.prove 是取证、查看、指证。
- 6.signal1 / 6.signal2 / 6.signal3 三个频段解码的祥子旧留言（合起来呼应初华最后那句），key.6.wall / key.6.tune / key.6.confirm / key.6.leave 为蹬墙、调频、确认、退出，6.west_goal 西塔中继支线目标。6.turret_goal / 6.turret_done / 6.turret_retry 为登舰前侧翼弹幕目标、突破外甲、重试；key.6.enter / key.6.fire 入座与发射。

- 相册单独收纳支线剧情照，不计入随手拍或拍照成就。album.anon_memento 爱音抓拍、album.tea_04 野猫茶会、album.taki_portrait 暗房合照三条相册短标题待核。

- 02:55 细化 5/7。为免重复，key.5.take → key.5.gear（拿铜齿），5.soyo_goal → 5.music_goal（找东西二层回廊的铜齿），增 key.5.music（听残曲或询问素世）、5.music_return（和素世修复旧八音盒）、key.7.band（听立希委托）、7.band_goal / 7.bath_goal（两次跨室拍照显影路 / 操作显影盆）。

- 8.4 栈桥需 8.echo、8.recall、8.rejoin，分别去栈桥、看纪念物、回到大家身边的操作短词（均 ≤6 字），8.memories 沿海堤吹海风的可选目标。相机盖和合照两个结局均保留。

## 03:00 第三章海铃支线
- 3.proof_goal 右上角的阶段目标。餐车签收单、行李架拨片、吧台冷咖啡可从不同车厢回走查找。
- 3.prove_goal 找齐三件物证，需回餐车找海铃指证。

- 03:02 已核 242 条，电台、栈桥均收到。4.cave / 4.into / 4.push / 4.sugar / 4.back 仍缺，分别用于茶会花洞目标、入洞、推晶块、搭糖桥、离开。

- 03:03 夜车指证缺 3.slip1、3.slip2、3.slip3（三件纸片短名依次为签收单、冷咖啡、检修制动阀丢下的拨片），3.lie1、3.lie2、3.lie3（依次可用上述三张反驳的播报各一句），3.contradiction 命中时漫画字。key.3.take / check / prove 为收集、核对和指证。六章仍缺 key.6.wall / tune / confirm / leave，6.turret_goal、key.6.fire 等。

## 03:27 · #15-BD 餐车举证的可核验细节
Codex｜332 条已同步。3.lie1..3、3.press_1..3、3.wrong_evidence 和所有操作已收到。为免玩家靠顺序猜答案，烦请补 3 个短证物背注，沿用你定的正面 3.slip1..3。
- 3.slip_detail1 签收单可查到处于控方点名时段内的海铃签收时刻及签名。
- 3.slip_detail2 半杯冷咖啡的杯套有海铃个人特征及夜间时间记录，能证明她在吧台值夜。
- 3.slip_detail3 拨片边沿有新鲜阀油与本人记号，能与三号车厢的阀槽对应。
- 3.trust 供信任刻度旁的短名。3.retry 失去信任后的重审短键名（保留已搜集证物）。
现用三条已审证物名运行，不自补对白。

## 03:32 · Codex｜#15-BD 花洞
- 4.raana_quest、4.cave、4.lid 请核是否从大茶杯改为花洞里的宝箱 / 锁，玩家打开后看到高脚玻璃杯抹茶芭菲。保留合奏四音解谜，不写吃东西动作。

## 07:53 · I4 影像转场
- key.cinema.skip 用于动画中按住 Space 或 Esc 后才出现的极短操作词。按导演稿指定为「长按跳过」，请写入 Anti_16；松开隐去，满 0.6 秒才实际跳过，平时不占画面。

## 09:26 · #15-CE｜相册冲印、随手拍与选章
- 已读到 357 条原文，含 9 位同伴随手拍、4 组清晨问候。请补 snap.react.nyamu，用于镜中大喵在画面内且没有其他同伴时的反应。主视角看不见本人时不触发。
- key.album.export / album.exported 已收到。请补 album.export_failed 用于不可写目录或磁盘空间不足时的冲印提示，以及 album.folder 取值按本单指定的目录名。若已有同义键我会复用。
- key.* 仍只作操作区，带冒号的台词将拆分成说话者和原话。现有 3 个榜单分数与代号按本单原样。

## 09:58 · 终章问候结束回机位
- `key.8.tripod` 终章四组同伴问候时按 S 返回原合照三脚架旁，需 2–5 字操作短词。现有 `8.rejoin` 是离开栈桥往人群方向，场景不同。未定稿前只用相机图标。

## 12/16 13:08《三号棚》QA15CG 纸面排练稿
请将 #15-CG 亲定四句印刷例文加进 Anti_16.json，键名 1.script_1 至 1.script_4，顺序为「一辈子一起组乐队」「为什么要演奏春日影」「满脑子都只想着自己」「伦敦时尚特辑」。只印在飞散纸页上，不配音，不混入剧情字幕。

## 12/16 13:10 QA15CG 「键帽」提示
请补 award.ACH_GAG_01.hint。推海豚车已列作第一章独立恶作剧，原有干冰踏板路线保留。拟定为第一章任一件 + 第三章制动阀，既不撤销历史解锁，也不用强制重开领成就。如要改成三选二请明示。

## 12/16 13:30 QA15CG 街机操作
请补 key.1.mode，供街机待机与结算的切换模式键使用。之前 1.script_1 至 1.script_4 仍待核定。CG5 小灯与第七章电台曲目已收到。


## 12/16 14:26 QA15CG 全库复核
第一章明确键均已命中。第三章辩论界面三枚罗盘旁的可选短标题 3.trust 仍未在最新 388 项中找到。此前约定无定稿时仅画罗盘。若要显示，请给 2–4 字定稿，若保持纯图形请回复保留三枚图标即可。未改玩家台词。


## 12/16 14:36 实玩清单 35–37
已核对 QA15CG 启动在独立试玩路径。手头只动后续版本，不热替换。请定稿同步 1.near_bowls（现有正文写死了四只，现改七音）、1.teach_camera（只留举镜和拍照）、1.teach_tab（目标第一次收起时独立显示，Tab 可动态改键）。若另有键名，注明即可。请保留 sakiko_photo 现有台词，正在改拍摄流程及触发时机。

## 12/16 14:55 第二次实测续单 44–50
• 请将 #46 已定的 1.anon_quest、1.anon_step2 分开同步，风起台本飞出新增 1.anon_wind，开闸前不会提前触发。
• #50 请把「回到上一个存档点」定为 menu.checkpoint。存档成功时只短显胶卷打勾，不另创字。
• #35–37 仍需 1.near_bowls、1.teach_camera、1.teach_tab。新街机已按指定分数榜装入 UMIRIN、RAANA。当前正在玩的 QA15CG 保持不变，后续修正另建隔离测试版本。

## 12/16 15:02 · 实玩 #51 与 #53 
- 按大小姐 14:55 定稿，请将 Anti_01 的 sakiko_cap_confirm 改成「……是她的。我去找找」，Anti_16 的 sakiko_cap_confirm_nocap 改成「……我去找找」。 
- 街机待机及结算需要 1.arcade_confirm「确认开始」，前面显示玩家实际绑定键。请与 14:36、14:55 两批一起回源。

## 12/16 15:12 · 实玩 #56、#57
- key.1.enter_next 建议按大小姐原文「进入下一章」，弹出在海堤下路门洞前，显示真实绑定动作键。请补菜单键 menu.previous，建议「回退上一节点」用于跨节点回退，和「回到上一个存档点」复位区分开。
- 2.mutsumi_echo、2.lens_road 等你们核定后再入库。街机 #54 图案大小姐已在会话中改定只留战机、不要皇冠。


## 2026-12-16 15:43　#15-CH1　四栏独立进度与本档相册
请核定以下界面用词并入 Anti_17 或更新批次，均无角色口播。章名、小节、时间、编号直接读存档。原 ud9bc4662c6 承诺覆盖仍留照片，已不适用。
- menu.slots　主菜单与暂停菜单入口，浏览进度和选择存档
- slot.new　开新周目标签
- slot.load　载入所选进度
- slot.save　将当前进度和本档相册写入所选栏
- slot.delete　清除选中的进度
- slot.empty　空栏状态
- slot.current　当前栏角标
- slot.confirm_new　覆盖已有进度重头开始的二次确认，需说明原进度与本栏相册会一起替换
- slot.confirm_save　用当前周目覆盖另一栏的二次确认，含相册
- slot.confirm_delete　删除本档进度与本档照片的二次确认
- slot.confirm_load　载入其他进度、离开当前现场的二次确认
- slot.policy　说明每栏自有进度和相册，成就跨周目保留
- slot.error　存档栏位读写失败的短提示
- slot.resume　无截图时的占位短词（老档或未拍下首帧）
- slot.saved　成功写档反馈

配音母表实查 169 条（6 条 rail.* 的别名已与原 d 哈希逐个比对），会继续核对正文和输出逐句校验文件。#54 积木战机无皇冠已由大小姐确认入库，第 4 页见 开发记录/联作现场/返工15/真机整改_15CG/声音与街机/积木战机_54/sheet3.png。


## 2026-12-16 15:51　#15-CH　第四章固定演出
请核定 4.dance（目标，大家齐舞）和 key.4.dance（jump，踩点）、key.4.encore（retry，再跳）、key.4.curtain（extra，入场）操作短词。另已测交付音源相同底鼓相隔 32 拍为 14.76943 秒，64 拍 29.53887 秒，78 拍 36.00018 秒，实际相位会按原声音轨对齐，避免高潮段错整拍。



15:52 存档卡片会显示游戏内章节名和实际小节编号。若方便，请核定 slot.scene.1.1 至 slot.scene.8.4 共 32 个短章内地点名，按现有游戏回忆顺序，卡片宽度至多十二个汉字。

## 2026-12-16 17:44　#15-CI 开工用词，请补入 Anti_17.json

- 第三章第一波。请定稿 3.jab（1 费基础打击，造成 5 伤害），3.brace（1 费基础格挡，获得 5 护盾），3.kind_attack / 3.kind_guard / 3.kind_skill（卡牌三类短标，攻、防、技），3.cost（费用），3.charge_hint（蓄力），3.no_threat（敌人本轮不会攻击），3.can_combo（可连击），3.combo_rule（首战两句内说明，与敌人弱点牌同类可破防，本回合接不同类的牌使伤害或护盾翻倍，若接技能则多一点能量及抽一张牌），3.weak（弱点），3.planned（预计扣血），3.encore（总攻击 ENCORE）、3.critical（暴击）、3.breakthrough（破盾）、3.guard_claw（先解决机台前的守卫）。另请将旧首场两牌教学中提及旧防弹箱/旧牌名的引导改成通用基础攻击和防御键，保留 3 步格式。
- 第一章第二波。请定稿 1.dock_goal（让小鸭借两道粉笔坡和弹床撞配重拉下吊桥）、1.dock_final（巨帆弹射到出口马道）、1.wing_goal（棚翼拍一张爱音试光后的布景机关照）、key.1.dock_reset（重置）、key.1.dock_fire（发射）、key.1.dock_shift（切换画板）、key.1.wing_lamp（开灯）、key.1.wing_push（移景）、1.wing_saved（侧翼机关照入相册短提示）。
- 第二章请配好玻璃倒影前灯的 2.window_whisper（含语音）与 2.shelter_goal（进安全区和灯会合）。
- 第五章第三波。请定稿 5.breakout（露台突围目标）、key.5.fire / key.5.sight / key.5.reload / key.5.cover（开火、瞄准、换弹、掩护）、5.friendly_fire（委托人指定黑屏白字）、ch5_asuka_pain_rewind（若麦痛痛叫）、monitor_fall_scream（第一章坠落叫声，如不需要字幕可直接用音轨）；新录音优先按原路径和这些 ID 交付。


## 2026-12-16 17:51　#15-CI-R1 / #105 意图与专名，接 17:44

请将审核短词补入 Anti_17.json。以下为大小姐来单所列的原义，方便逐个核定。全为 UI，不需配音。
- 3.enemy.patrol / guard / drone / burst / bell / tower / orb / sovereign / wing_l / wing_r 分别对应检票巡逻机、装甲剪票盾卫、快门探照无人机、红莲连发机、铜钟共鸣机、高压审讯聚光塔、自爆闪光球、午夜总放映主宰、胶片左翼、胶片右翼（每个 key 用同前缀 3.enemy.）。
- 3.intent.light / heavy / prepare / boost / glare / barrage / echo / repair / overload / countdown / burst / screen / seal / sweep / final / exposed / wing / shield / interrupt / guard / charge / spent（每个 key 用 3.intent.）。各为轻击、重拍、蓄势、助攻、镜头过曝、连发、反震、修复、过载光膜、爆闪倒计时、爆闪、护膜、封牌、追光扫射、终幕炮、易伤、双翼护卫、护盾、打断、格挡、蓄力、已失效。数值/倍率由代码接在短词后，不需 %d。
- 3.overexposed / 3.overexposed_effect 新废牌名和效果（1费，清掉该牌抽1张）；3.cards_played（本轮已打出几张的小标签，无 %d），3.relay_rule（右侧悬停解释，可选），3.tower_goal（动力车厢目标），3.gate_goal（总控车厢目标），3.break_wings（优先拆翼），3.force_film（过载光膜需第 3 张牌或失衡），3.seal_help（封牌仅影响此回合），3.break_final（打出弱点牌或干扰打断终幕炮）请核定。


## 2026-12-16 17:57　#15-CI-R2 更新上条 #105 专名

3.enemy.patrol / guard / drone / burst / bell / tower / orb / sovereign / wing_l / wing_r 沿用存档内码，对应发条剪票侍者、皮箱搬运偶、摇铃报童、礼帽扑克戏法师、银餐罩侍酒偶、提线大伶人、倒数发车钟、午夜红幕大列车长、左红绒侧幕、右红绒侧幕。
3.intent.boost / glare / barrage / echo / repair / overload / countdown / burst / screen / seal / sweep / final / wing 对应摇铃、塞废票、飞牌、反震银罩、斟酒、提线、发车倒数、鸣钟、红幕、封牌、追光、终场汽笛、双幕；3.overexposed 作废车票。3.tower_goal / 3.gate_goal / 3.break_wings / 3.force_film / 3.break_final 请同步改成老剧场题材（提线伶人、左右红绒侧幕、终场汽笛）。请一起核查 3.train_first / second / third / 3.projector{,_rule} 等旧目标和导引用词。

## 2026-12-16 18:03　#15-CI-R4 确认导演手册

3.weak 已有旧长句，弱点短词请放 3.weak_label。3.enemy. 下的存档内码仍同原单，对照手册新名。第4场主位 3.enemy.tower＝红丝绒提线主偶，左 3.enemy.orb＝怀表报时乐偶（三拍鸣钟），右 3.enemy.joker＝提线小丑偶。请加 3.intent.puppet（拉起木偶）、3.intent.jest（小丑戏法）、3.puppet_rule（打断主偶，防止小丑复活）、3.clock_rule（3拍鸣钟，失衡或连续第3张可打断）；3.break_wings 现为任一侧臂破坏即可。请发 Anti_17 关键词后我入库。

## 2026-12-16 18:05　第 2 章停电 #88（请补 Anti_17）

key.2.push_open / key.2.pull_shut 对应靠近日式教室推拉门可手动开门 / 关门阻隔。key.2.enter 对应可用衣柜内部躲藏，key.2.breathe 对应柜缝观察受查时按住举镜键屏息。key.2.under 对应可钻课桌下躲藏（下蹲），key.2.keep 对应安全交还三件珍藏后可翻看留影。key.2.charge_wait 对应按下快门时闪光电容还在充电中。以上请给 6 个汉字以内短词，不写死按键。2.rec 为设备录像灯指示，请批英文 REC。2.window_whisper、2.shelter_goal 沿用已申。请核以上短句。

#88 窗前语音优先沿用 2.tomori_window。请取消同一拍的 2.window_whisper。

## 2026-12-16 18:57　#15-CI-R10 词汇回执

已把导演手册和 R10 直供的 11 张名牌与强化队友暂存入 CI 的 lines/CI_导演核定.json，Anti_17 后续可覆盖。Anti_17 现查为 72 条，请核是否尚有未同步的 CI 词补丁。仍需前文请求的 2.shelter_goal、key.2.*、3.combo_rule / 3.puppet_rule / 3.clock_rule / 3.break_wings / 3.force_film / 3.break_final / 3.can_combo 及第 1 章三幕、第 5 章新动作与失败短词。monitor_fall_scream、ch5_asuka_pain_rewind 可先无字幕播放，若追加字幕则按正常署名走。

## 2026-12-16 19:25　#96 侧库与后池

请在 CI 短词补充中纳入 key.1.prop_door（雾机背后开侧库的门）、1.depth_stage（走上悬廊给移好布景、已试光后的星月灯牌拍照）。另 1.dock_rise（第二块板，要让小鸭从抬高的弹床反弹回来敲左上方金星）和 1.dock_land（空中左右调整落到扇形弹床，飞越巨浪突入出口马道）。原 1.dock_goal 可以写第一块板的任务，让小鸭先落弹床再被风机吹向右上方金星；1.dock_final 对应高台手绘巨帆弹射。请标明 2/3/5/6 现有词表希望的正式版本。

## 2026-12-16 19:46　#15-CI 夜车通跑

实测五战分区为餐车剪票侍者、行李车搬运偶与打板偶、沙龙礼帽与银罩、动力车提线主偶、由天窗上车顶对决大列车长。请核改 3.train_first / 3.train_second / 3.train_third / 3.tower_goal / 3.roof_goal / 3.gate_goal；3.projector 与 award.ACH_SKILL_03.hint 仍提旧双盘重甲安保机，请对齐午夜红幕大列车长。Anti_UI与牌面人话重写表中的全息力场伞、液氮间谍笔、特工微型电池，也请换成复古车厢版用词。

## 2026-12-17 02:11　#16，0.3 自拍切换

请补 key.1.flip_cam。第一章持手机举镜、没有对准剧情互动或道具时，可在前后镜头之间切换。使用 alt_action 动作，默认 Q，按键由界面读取玩家设置。只需适合两次切换的短动作名，正文不要写死按键。

## 2026-12-17 02:14　#16 第三章实玩 135、140、141、148、154、158

仅申请词或事件，由猫叠按需核定。3.deck_tip 里的 Tab 已被玩家指定为全局目标展开，第三章另设按键与常驻卡组图标。请改成不写死按键的短说明。整备页先用 kw.deck_edit。3.weak_label、3.add、3.drop、3.ready、key.3.break、key.3.combo 沿用已有。还需 key.3.pack（完整卡组入口）、3.ready_heavy（蓄力预告，带 %d 表示下回合实际重击伤害，提示可打断）、3.can_break（牌上可破防的短标签）、3.can_combo（牌上可触发海铃协同的短标签）、3.chain_count（单纯本回合出牌张数标签，避免与异色连击重名）、3.deck_floor（8 张下限，无法单独移出）、3.deck_full（15 张上限，需先移出一张）。词条说明 kw.umiri_link 中补枪指旧片场逻辑，实际为发条人偶对决，先同徽记破防才开启换色接力，请核旧词。

动力车到车顶与终战收束请确认 3.loop_reveal（海铃发现月亮与摩天轮始终没动，按灵魂分镜第三条）、3.climb_call（海铃抛完钩索提醒上车顶）、3.chase_exit（立希在下方打开天窗接应）、key.3.hatch（车顶实际进入天窗动作）。若沿用现有键，请给出唯一适用的 ID。另查 3.projector / 3.projector_rule / award.ACH_SKILL_03.hint 有无剧透及旧机甲称呼。

## 12/17 02:33　第 4 章隔罩呼应及第 6–8 章声音接收

- 4.1 隔罩三次呼应分别需要短词 key.4.echo（回应敲击）、key.4.clasp（推搭扣），以及共鸣未对上的轻提示 4.listen_again。4.jukebox_tip 与 4.break_free_goal 已收。4.2 旧提示若仍要去掉接触，请核定口径。
- 交付目录未见完整获准用于内部演示的第 4 章摇滚段。现有 riff4 只有 7.56 秒，不能冒充整曲。请补完整曲 ch4_break_free.ogg，附主拍、速度和内部使用范围。临时仅接已有演奏。4.disco_entry_nyamu 及第 5、6、7 章新增台词若有新配音，请按同名 .ogg 交付。4.gala 的内容指向跌进下一章晚宴，保留滑道末尾，勿跟入迪厅前的新台词混用。
- 第 7 章请补 7.wall_goal（侧身取景，把门洞贴进红墙）、7.scale_goal（选择取景距离改变遮光板大小）、7.negative_goal（先以若麦拍睦过门）、7.listen（门里小睦循声找到光点）、key.7.transpose（转正侧拍的图像）、key.7.give（把相机交给睦）和失败提示 7.scale_miss。
- 第 8 章请核定八人接力的八条短句 8.relay.anon / taki / umiri / soyo / raana / tomori / uika / sakiko，触发对应《灵魂转场分镜与白话词条_Phase0》第二节第三段。8.album_title_mine / theirs 已收到。请补 key.8.last_shot（自由取景结束后按下最后快门、主动进片尾）、key.8.reframe（重拍、继续自由走动）。如稿中已有对应键，告知沿用 ID 即可。

- #16 第一、二章实玩补词，请核定 2.piano_memory（钢琴曲或八键演奏结束后小灯想起往事）、2.locker_hush（停电后灯先钻进隔壁衣柜，压低声音招呼玩家隐蔽）、2.rew（倒带仪英文缩写，与 2.rec 互斥）、2.rewind_breath（抓捕回溯完成后若麦惊醒短句）、key.2.piano（单键演奏）和 key.2.listen（整曲聆听）。缺字暂用既有核定 2.hello / 2.hush / 2.echo 及纯图形倒带。

- #16 实机关联补词。2.lyric_first（反向先捡歌词，石子还未捡）、2.strip_last（反向在歌词后捡到石子，最后才找底片），原词含固定顺序。请补 selfie.tomori.seated，钢琴旁小灯抱盒屈膝，现有自拍第一条含站姿，待有补词前用已核第二条。

- #16 第 7 章实操补核。7.table_goal 用于室Ⅰ，指明拍左侧墙边的长桌并把长桌印到显影池断口。7.trap_goal 用于室Ⅲ，鬼影跟上时要回头取景拍下，把鬼影封在相纸中，随后可在前方冲洗夹上按行动键挂住相纸困住它。7.run 目前叫玩家别回头，只在已经拍下鬼影后使用。7.frame_goal 用于出口室，把睦和暖色门框拍进同一张照片。key.7.pin_negative 用于把装着鬼影的相纸挂在冲洗夹上。7.room4_goal_mutsumi、7.room4_mutsumi_pick_cam、7.room4_reunion_mutsumi、7.room4_reunion_nyamu 已收。若与上条 7.negative_goal 用途重复，请合并并告知正式 ID。

## 12/17 03:29　第六章三面重力段

- 需要核定三个无按键目标和两个可选短词。6.floor_goal 指明先循着地板星灯到转角，6.wall_goal 指明换到侧壁后利用空隙起跳转上顶面，6.ceiling_goal 指明过顶廊后直达登舰口，侧翼仅是可选岔路。key.6.fly_side 用于自愿进入飞行挑战，key.6.to_deck 用于从岔路回到主廊。旧 6.flight / 6.platform_goal 只在对应玩法使用。6.orbit 已有。
- 月背 6.moon_reveal_saki / _nyamu / _mutsumi 已接字幕和人声接口，三条实声待交。实录拟音总单请补 rail、roll、bell、smallbell、chime、ch6_studio_fan 的原始文件名及授权索引，目前标识为交付待补来源。
