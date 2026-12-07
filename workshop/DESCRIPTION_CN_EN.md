# 无限耐久与保鲜 - Infinite Durability & Freshness

---

## 中文简介（可直接粘贴至 Steam 创意工坊）

### 功能介绍
让亨利（及剧情中其他可操控角色）与坐骑的装备告别频繁修理，并让所有食物与鲜草药彻底不再腐烂：

- **装备无限耐久（仅玩家与坐骑生效）**：覆盖全部近战武器、弓/弩/火铳、护甲、头盔、兜帽、盾牌、衣物、鞋子、火把以及马匹装备（马鞍、马铠、马蹄铁等）。敌人护甲在战斗中仍正常破损，不破坏战斗平衡。
- **拦截昏迷掉耐久**：关闭被打晕/昏迷时装备耐久大幅扣除的惩罚；同时保留磨刀石、打铁等主动互动机制，以及原版脏污/沾血和修理包机制。
- **食物与鲜草药全容器永不腐烂**：原版及 DLC 全部会腐烂的食物（生熟食、熏制食品、奶酪、果蔬等）与鲜草药均设为永不腐败，无论放在背包、马背还是共享储物箱，跳过数十天或跨地图旅行都不会腐烂。
- **自动兼容新装备**：装备无限耐久采用隐藏常驻 Buff 实现，未来官方更新或第三方 Mod 新增的武器/防具全部自动生效。
- **轻量生效提示 & 卸载零残留**：每次载入存档时右上角会短暂提示“无限耐久与保鲜已生效”；Buff 隐藏不占状态栏图标且为非持久化设计，随时取消订阅或卸载不污染存档。

### 旧存档说明
- 本 Mod 零第三方 DLL 依赖、订阅即用，仅阻止**安装之后**的损耗与腐烂。
- 旧存档中已经受损的装备，修理一次满耐后即永久保持 100%；尚未腐烂的食物会定格在当前新鲜度，新获得的食物恒为 100%。

### 控制台命令（需开启 `-devmode`）
- `idf_status`：查看当前开关状态、玩家与马匹 Buff 挂载状态
- `idf_toggle`：临时关闭 / 重新开启装备无限耐久 Buff
- `idf_reapply`：手动重新挂载玩家与马匹 Buff
- `idf_notify`：开关读档时的右上角飘字提示

### 兼容性
- 全程采用官方 **PTF（局部补丁表）+ 原生 Lua** 方式：食物/草药补丁表仅对 197 条带腐败倒计时的条目输出 `Id` 与 `DecayTime="0"` 局部属性（不覆盖其他 Mod 对价格、重量、营养值的修改，也不触碰任何武器、护甲、马具、药水或商店表），`rpg_param` 补丁仅覆写昏迷掉耐久两项参数。
- 与负重 Mod、商店 Mod、画质/光照 Mod、武器/防具 Mod 及绝大部分 PTF Mod 完全兼容；原版无任何任务物品带有腐败倒计时，不会影响任务推进。

---

## English Description (Steam Workshop)

### Features
Eliminate tedious gear repair loops and food spoilage while keeping combat balance and immersion intact:

- **Infinite Gear Durability (Player & Horse Only)**: Covers all melee weapons, bows, crossbows, firearms, armor, helmets, hoods, shields, clothing, shoes, torches, and horse tack (saddles, caparisons, horseshoes). Enemy armor still degrades normally in combat.
- **No Unconsciousness Gear Penalty**: Prevents sudden equipment durability loss when knocked unconscious, while preserving grindstone sharpening, blacksmithing, dirt/blood mechanics, and vanilla repair kits.
- **Zero Spoilage Everywhere**: All perishable foods (base game + DLC) and fresh herbs never spoil — whether kept in Henry's inventory, on your horse, or inside shared stashes, even across long time skips and region travel.
- **Future-Proof & Clean Uninstall**: Equipment protection runs via a hidden, non-persistent buff (`is_persistent="false"`), automatically protecting weapons and armor added by DLCs or other mods and leaving zero save-file traces if unsubscribed.
- **Subtle Activation Toast**: Displays a brief native notification once on save load confirming activation (no persistent HUD buff icon).

### Existing Saves
- Pure native PTF + Lua with zero third-party DLL dependencies.
- Prevents all **future** wear and decay: repair already-damaged gear once to keep it at 100% forever; partially aged food freezes at its current freshness, while newly acquired food stays at 100%.

### Console Commands (Optional, `-devmode`)
- `idf_status` — Print mod status and player/horse buff state
- `idf_toggle` — Toggle player & horse durability buff on/off
- `idf_reapply` — Force re-apply durability buff to player and horse
- `idf_notify` — Toggle save-load notification toast

### Compatibility
- Built with official partial-attribute **PTF** patches and native Lua: the item patch only outputs `Id` and `DecayTime="0"` for the 197 perishable food and fresh herb entries (preserving price, weight, and nutrition edits from other mods and never touching weapons, armor, potions, or shop inventories), while `rpg_param` only overrides the two unconsciousness wear keys.
- Verified that no vanilla quest item uses `DecayTime > 0`.
