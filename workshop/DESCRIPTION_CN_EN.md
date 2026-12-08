# 无限耐久与保鲜 - Infinite Durability & Freshness

> [!TIP]
> 上传至 Steam 创意工坊时，请直接全选复制同目录下的 [`DESCRIPTION_STEAM_BBCODE.txt`](./DESCRIPTION_STEAM_BBCODE.txt)（已按 Steam 官方 BBCode 排好版，粘贴即生效）。本文件为对应的 Markdown 阅读版。

---

## 中文简介

把时间留给波西米亚的冒险，而不是反复修甲和扔烂苹果。让亨利与爱马的装备始终如新，让所有食物与鲜草药再也不发霉变质——同时完整保留敌人破甲、磨刀打铁与原版沉浸体验，订阅即用，随时取消订阅无存档残留。

### 功能亮点
- **亨利与爱马装备永不磨损**：覆盖全部近战武器、弓、弩、火铳、护甲、头盔、兜帽、盾牌、衣物、鞋子、火把，以及马鞍、马铠、马蹄铁等全套马具。剧情切换操控其他角色或更换坐骑时，保护都会自动跟上。
- **敌人破甲照常生效，战斗不失衡**：耐久保护只作用于玩家和你的坐骑，敌人的护甲与盾牌在战斗中依然正常破损，保留原汁原味的拼杀手感。
- **告别昏迷掉耐久，保留原版小玩法**：被打晕或昏迷时不再大幅扣除装备耐久；磨刀石开刃、铁匠铺打铁、脏污沾血去澡堂清洗以及原版修理包全部完整保留。
- **全容器食物与鲜草药永不腐烂**：涵盖原版及 DLC 共 197 种会变质的食物与鲜草药（生熟肉食、熏制食品、面包、奶酪、果蔬与刚采的鲜草药），无论放在随身背包、马背行囊还是共享储物箱，跳过很多天或跨地图旅行都不会腐烂。
- **新装备自动兼容**：后续官方更新、DLC 或其他 Mod 新增的武器、防具和马具全部自动享受无限耐久保护。
- **零打扰、无痕卸载**：没有多余弹窗菜单，也不会在状态栏留下常驻图标；只在读档进入游戏后右上角轻轻提示“无限耐久与保鲜已生效”（已适配 16 国游戏语言）。随时取消订阅即可卸载，不污染存档。

### 旧存档能直接用吗？
完全可以，中途随时订阅都安全。本 Mod 只会阻止**安装之后**的新磨损与腐烂：
- **已经受损的旧装备**：找工匠或用修理包修满 100% 一次，之后就会永远停在 100%。
- **已经掉新鲜度的旧食物/草药**：会定格在当前新鲜度不再继续变质；之后新获得、新采摘或新烹饪的食物与鲜草药一直保持 100%。

### 兼容性
- 零第三方前置依赖，订阅即用。
- 与负重 Mod、商店/经济 Mod、画质与光照 Mod、各类新增武器/护甲/服装 Mod 及绝大多数玩法 Mod 和平共处。
- 对食物与草药仅关闭变质倒计时，不会覆盖其他 Mod 对价格、重量或饱食度的改动，也不会触碰任何武器、护甲、药水或商店表；已核查不影响任何任务推进。

### 可选控制台小指令（开启 `-devmode` 时可用）
- `idf_status`：查看当前开关状态，以及角色与坐骑的耐久保护是否生效
- `idf_toggle`：临时暂停或重新开启装备无限耐久保护（食物与草药保鲜需取消订阅后恢复原版）
- `idf_reapply`：手动为当前角色与坐骑刷新一次耐久保护
- `idf_notify`：开启或关闭读档时的右上角提示文字

---

## English Description

Focus on Bohemia, not repair kits and rotting apples. Keep Henry's and your horse's gear forever pristine and stop every food and fresh herb from spoiling — while keeping enemy armor wear, grindstones, smithing, and immersion intact. Subscribe and play with zero dependencies and clean uninstall.

### Highlights
- **Pristine Gear for Henry & Your Horse**: Protects all melee weapons, bows, crossbows, firearms, armor, helmets, hoods, shields, clothes, shoes, torches, and horse tack (saddles, caparisons, horseshoes). Automatically follows you when switching horses or playing as other characters during story sections.
- **Fair Combat Preserved**: Protection applies only to you and your horse. Enemy armor and shields still degrade normally in combat.
- **No Knocked-Out Durability Penalty**: Getting knocked unconscious no longer shreds your equipment condition, while grindstone sharpening, blacksmithing, dirt and blood, bathhouses, and vanilla repair kits remain untouched.
- **Zero Spoilage Everywhere**: All 197 perishable foods and fresh herbs across the base game and DLC (raw & cooked meats, smoked goods, bread, cheese, fruits, vegetables, and fresh herbs) stay fresh forever in your inventory, on your horse, or inside shared stashes — even across multi-day skips and region travel.
- **Future-Proof for New Gear**: Weapons, armor, and horse equipment added by future updates, DLCs, or other mods are protected automatically.
- **Clean HUD & Zero-Trace Uninstall**: No extra menus or permanent status icons cluttering your HUD — just a brief localized confirmation toast on save load (16 languages supported). Unsubscribe anytime with nothing left behind in your save.

### Existing Saves
Safe to add mid-playthrough. Stops all **future** wear and spoilage from the moment you subscribe:
- **Already-worn gear**: Repair it once to 100%, and it stays at 100% forever.
- **Partially aged food & herbs**: Freezes at current freshness and stops decaying; any newly acquired food or herbs stay at 100%.

### Compatibility
- Zero third-party dependencies — subscribe and play.
- Works cleanly alongside carry-weight mods, merchant/economy mods, graphics/lighting mods, custom weapon/armor/clothing mods, and almost all other gameplay mods.
- Only turns off spoilage timers on perishable foods and herbs — never overwrites price, weight, or nourishment edits from other mods, and never touches weapon, armor, potion, or shop tables. Verified safe for all vanilla quests.

### Optional Console Commands (with `-devmode`)
- `idf_status` — Check protection status for your character and horse
- `idf_toggle` — Pause or resume gear durability protection on the fly (food/herb freshness remains active until unsubscribed)
- `idf_reapply` — Refresh durability protection on your character and horse
- `idf_notify` — Toggle the save-load confirmation toast
