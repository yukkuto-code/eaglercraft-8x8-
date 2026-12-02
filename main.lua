-- name: BedWars Ultimate
-- id: bedwars_ultimate
-- version: 4.0.0
-- author: AI Helper
-- description: Enhanced Hypixel-style BedWars Map (Forge Buildings, Multi-Layer Bed Defense, Separate Diamond Islands & Mid Temple)

local function run(cmd)
    chat.command(cmd)
end

local game = {
    state = "idle",
    ticks = 0,
    wait_setup = -1,
    end_timer = -1,
    practice = false,
    team = "red"
}

local team_list = { "red", "blue", "green", "yellow" }

-- 各島の座標と向き設定（すべて中央(0,0)を向くように配置）
local islands = {
    red = {
        cx = -48, cz = 0,
        wool = "minecraft:red_wool",
        terracotta = "minecraft:red_terracotta",
        bed = "minecraft:red_bed",
        -- ベッド座標（中央側へ配置）
        hx = -43, hz = 0, fx = -44, fz = 0, bed_facing = "east",
        -- ジェネレーター（奥側）
        gx = -52, gz = 0,
        -- リスポーン位置
        sx = -48, sz = 0, yaw = -90,
        -- チェスト・ショップ装飾位置
        chest_x = -48, chest_z = -4,
        shop_x = -48, shop_z = 4
    },
    blue = {
        cx = 48, cz = 0,
        wool = "minecraft:blue_wool",
        terracotta = "minecraft:blue_terracotta",
        bed = "minecraft:blue_bed",
        hx = 43, hz = 0, fx = 44, fz = 0, bed_facing = "west",
        gx = 52, gz = 0,
        sx = 48, sz = 0, yaw = 90,
        chest_x = 48, chest_z = 4,
        shop_x = 48, shop_z = -4
    },
    green = {
        cx = 0, cz = -48,
        wool = "minecraft:green_wool",
        terracotta = "minecraft:green_terracotta",
        bed = "minecraft:green_bed",
        hx = 0, hz = -43, fx = 0, fz = -44, bed_facing = "south",
        gx = 0, gz = -52,
        sx = 0, sz = -48, yaw = 0,
        chest_x = 4, chest_z = -48,
        shop_x = -4, shop_z = -48
    },
    yellow = {
        cx = 0, cz = 48,
        wool = "minecraft:yellow_wool",
        terracotta = "minecraft:yellow_terracotta",
        bed = "minecraft:yellow_bed",
        hx = 0, hz = 43, fx = 0, fz = 44, bed_facing = "north",
        gx = 0, gz = 52,
        sx = 0, sz = 48, yaw = 180,
        chest_x = -4, chest_z = 48,
        shop_x = 4, shop_z = 48
    }
}

-- 独立した4つのダイヤ島
local diamond_islands = {
    { x = -28, z = -28 },
    { x = 28,  z = -28 },
    { x = -28, z = 28 },
    { x = 28,  z = 28 }
}

-- 中央島のエメラルドジェネレーター（4基）
local emerald_gens = {
    { x = -6, z = -6 },
    { x = 6,  z = -6 },
    { x = -6, z = 6 },
    { x = 6,  z = 6 }
}

local shop_items = {
    { name = "チームウール x16",         cost_item = "minecraft:iron_ingot", cost_name = "鉄",           price = 4,  give = "wool_16" },
    { name = "エンドストーン x12",       cost_item = "minecraft:iron_ingot", cost_name = "鉄",           price = 16, give = "minecraft:end_stone 12" },
    { name = "石の剣",                   cost_item = "minecraft:iron_ingot", cost_name = "鉄",           price = 10, give = "minecraft:stone_sword 1" },
    { name = "チェーン防具一式",         cost_item = "minecraft:iron_ingot", cost_name = "鉄",           price = 24, give = "armor_chain" },
    { name = "鉄の剣",                   cost_item = "minecraft:gold_ingot", cost_name = "金",           price = 7,  give = "minecraft:iron_sword 1" },
    { name = "鉄防具一式",               cost_item = "minecraft:gold_ingot", cost_name = "金",           price = 12, give = "armor_iron" },
    { name = "弓",                       cost_item = "minecraft:gold_ingot", cost_name = "金",           price = 12, give = "minecraft:bow 1" },
    { name = "矢 x8",                    cost_item = "minecraft:gold_ingot", cost_name = "金",           price = 2,  give = "minecraft:arrow 8" },
    { name = "金のリンゴ",               cost_item = "minecraft:gold_ingot", cost_name = "金",           price = 3,  give = "minecraft:golden_apple 1" },
    { name = "TNT x4",                   cost_item = "minecraft:gold_ingot", cost_name = "金",           price = 4,  give = "minecraft:tnt 4" },
    { name = "ダイヤの剣",               cost_item = "minecraft:emerald",    cost_name = "エメラルド",   price = 4,  give = "minecraft:diamond_sword 1" },
    { name = "エンダーパール",           cost_item = "minecraft:emerald",    cost_name = "エメラルド",   price = 4,  give = "minecraft:ender_pearl 1" },
    { name = "ダイヤ防具一式",           cost_item = "minecraft:emerald",    cost_name = "エメラルド",   price = 6,  give = "armor_diamond" },
    { name = "【強化】チーム攻撃力UP",   cost_item = "minecraft:diamond",    cost_name = "ダイヤモンド", price = 4,  give = "upg_sharp" },
    { name = "【強化】チーム防御力UP",   cost_item = "minecraft:diamond",    cost_name = "ダイヤモンド", price = 4,  give = "upg_prot" },
    { name = "【強化】チーム採掘速度UP", cost_item = "minecraft:diamond",    cost_name = "ダイヤモンド", price = 2,  give = "upg_haste" }
}

local function parse_arg(args)
    if type(args) == "table" then
        args = args[1] or ""
    end
    if type(args) ~= "string" then
        return ""
    end
    return string.lower(string.match(args, "^%s*(.-)%s*$") or "")
end

local function ensure_teams()
    for i = 1, #team_list do
        local t = team_list[i]
        run("team add bw_" .. t)
        run("team modify bw_" .. t .. " color " .. t)
        run("team modify bw_" .. t .. " friendlyFire false")
    end
end

local function build_single_island(d)
    -- 1. 浮島の岩盤・石レンガ土台（逆ピラミッド風の立体構造）
    run(string.format("fill %d 191 %d %d 191 %d minecraft:cobblestone", d.cx - 2, d.cz - 2, d.cx + 2, d.cz + 2))
    run(string.format("fill %d 192 %d %d 193 %d minecraft:stone", d.cx - 4, d.cz - 4, d.cx + 4, d.cz + 4))
    run(string.format("fill %d 194 %d %d 195 %d minecraft:stone_bricks", d.cx - 6, d.cz - 6, d.cx + 6, d.cz + 6))
    -- 床面（滑らかな石＋チームカラーのテラコッタ縁取り）
    run(string.format("fill %d 196 %d %d 196 %d %s", d.cx - 6, d.cz - 6, d.cx + 6, d.cz + 6, d.terracotta))
    run(string.format("fill %d 196 %d %d 196 %d minecraft:smooth_stone", d.cx - 5, d.cz - 5, d.cx + 5, d.cz + 5))

    -- 2. 鍛冶場（資源ジェネレーター小屋＋屋根）
    run(string.format("fill %d 196 %d %d 196 %d minecraft:iron_block", d.gx - 1, d.gz - 1, d.gx + 1, d.gz + 1))
    run(string.format("setblock %d 196 %d minecraft:gold_block", d.gx, d.gz))
    -- 4本の柱（石レンガ塀）
    run(string.format("fill %d 197 %d %d 199 %d minecraft:stone_brick_wall", d.gx - 1, d.gz - 1, d.gx - 1, d.gz - 1))
    run(string.format("fill %d 197 %d %d 199 %d minecraft:stone_brick_wall", d.gx + 1, d.gz - 1, d.gx + 1, d.gz - 1))
    run(string.format("fill %d 197 %d %d 199 %d minecraft:stone_brick_wall", d.gx - 1, d.gz + 1, d.gx - 1, d.gz + 1))
    run(string.format("fill %d 197 %d %d 199 %d minecraft:stone_brick_wall", d.gx + 1, d.gz + 1, d.gx + 1, d.gz + 1))
    -- 鍛冶場の屋根（チームウール＋頂上ランタン）
    run(string.format("fill %d 200 %d %d 200 %d %s", d.gx - 2, d.gz - 2, d.gx + 2, d.gz + 2, d.wool))
    run(string.format("fill %d 201 %d %d 201 %d %s", d.gx - 1, d.gz - 1, d.gx + 1, d.gz + 1, d.terracotta))
    run(string.format("setblock %d 202 %d minecraft:sea_lantern", d.gx, d.gz))

    -- 3. ショップ台座＆チームチェスト（エンダーチェスト）
    run(string.format("setblock %d 197 %d minecraft:ender_chest", d.chest_x, d.chest_z))
    run(string.format("setblock %d 197 %d minecraft:emerald_block", d.shop_x, d.shop_z))
    run(string.format("setblock %d 198 %d minecraft:lantern", d.shop_x, d.shop_z))

    -- 4. ベッド本体と3層防衛（木材 -> エンドストーン -> チームウール）
    local min_x = math.min(d.hx, d.fx)
    local max_x = math.max(d.hx, d.fx)
    local min_z = math.min(d.hz, d.fz)
    local max_z = math.max(d.hz, d.fz)

    -- 外側（チームウール層）
    run(string.format("fill %d 197 %d %d 199 %d %s", min_x - 2, min_z - 2, max_x + 2, max_z + 2, d.wool))
    -- 中間（エンドストーン層）
    run(string.format("fill %d 197 %d %d 198 %d minecraft:end_stone", min_x - 1, min_z - 1, max_x + 1, max_z + 1))
    -- 内側（オーク木材層）
    run(string.format("fill %d 197 %d %d 197 %d minecraft:oak_planks", min_x - 1, min_z - 1, max_x + 1, max_z + 1))
    -- ベッド設置空間をくり抜いてベッドを配置
    run(string.format("fill %d 197 %d %d 197 %d minecraft:air", min_x, min_z, max_x, max_z))
    run(string.format("setblock %d 197 %d %s[part=head,facing=%s]", d.hx, d.hz, d.bed, d.bed_facing))
    run(string.format("setblock %d 197 %d %s[part=foot,facing=%s]", d.fx, d.fz, d.bed, d.bed_facing))
end

local function build_diamond_islands()
    for i = 1, #diamond_islands do
        local di = diamond_islands[i]
        -- 浮島土台
        run(string.format("fill %d 193 %d %d 194 %d minecraft:stone", di.x - 2, di.z - 2, di.x + 2, di.z + 2))
        run(string.format("fill %d 195 %d %d 195 %d minecraft:stone_bricks", di.x - 3, di.z - 3, di.x + 3, di.z + 3))
        run(string.format("fill %d 196 %d %d 196 %d minecraft:quartz_block", di.x - 3, di.z - 3, di.x + 3, di.z + 3))
        -- ダイヤ台座＆アーチ屋根
        run(string.format("setblock %d 196 %d minecraft:diamond_block", di.x, di.z))
        run(string.format("fill %d 197 %d %d 199 %d minecraft:quartz_pillar", di.x - 2, di.z - 2, di.x - 2, di.z - 2))
        run(string.format("fill %d 197 %d %d 199 %d minecraft:quartz_pillar", di.x + 2, di.z + 2, di.x + 2, di.z + 2))
        run(string.format("fill %d 200 %d %d 200 %d minecraft:light_blue_stained_glass", di.x - 2, di.z - 2, di.x + 2, di.z + 2))
        run(string.format("setblock %d 201 %d minecraft:sea_lantern", di.x, di.z))
    end
end

local function build_mid_island()
    -- 1段目（広大な石レンガ広場）
    run("fill -7 192 -7 7 194 7 minecraft:stone")
    run("fill -10 195 -10 10 195 10 minecraft:stone_bricks")
    run("fill -10 196 -10 10 196 10 minecraft:smooth_stone")
    -- 十字の模様（磨かれた安山岩）
    run("fill -10 196 -2 10 196 2 minecraft:polished_andesite")
    run("fill -2 196 -10 2 196 10 minecraft:polished_andesite")

    -- エメラルドジェネレーター4基
    for i = 1, #emerald_gens do
        local eg = emerald_gens[i]
        run(string.format("fill %d 196 %d %d 196 %d minecraft:emerald_block", eg.x - 1, eg.z - 1, eg.x + 1, eg.z + 1))
        run(string.format("setblock %d 197 %d minecraft:emerald_block", eg.x, eg.z))
    end

    -- 中央シンボルモニュメント（2段目テラス＋屋根）
    run("fill -4 197 -4 4 197 4 minecraft:stone_bricks")
    run("fill -3 198 -3 3 198 3 minecraft:quartz_block")
    -- 4隅の柱
    run("fill -3 199 -3 -3 203 -3 minecraft:quartz_pillar")
    run("fill 3 199 -3 3 203 -3 minecraft:quartz_pillar")
run("fill -3 199 3 -3 203 3 minecraft:quartz_pillar")
run("fill 3 199 3 3 203 3 minecraft:quartz_pillar")
-- 屋根とシーランタン
run("fill -4 204 -4 4 204 4 minecraft:stone_brick_slab")
run("fill -2 205 -2 2 205 2 minecraft:emerald_block")
run("setblock 0 206 0 minecraft:sea_lantern")
end
local function place_rule_lectern()
local book_nbt = [[minecraft:lectern[facing=north,has_book=true]{Book:{id:"minecraft:written_book",count:1,components:{"minecraft:written_book_content":{title:"BedWars ルールブック",author:"BedWars Admin",pages:['{"text":"【BedWars 基本ルール】\n\n1. 自島のベッド（3層防衛済）を守りながら敵ベッドを破壊しよう！\n\n2. ベッドがある間は何度でも復活できます。\n\n3. ベッド破壊後に倒されると脱落になります。"}','{"text":"【資源の集め方】\n\n・鉄 / 金：自島の鍛冶場小屋で自動湧き。\n\n・ダイヤ：4つの独立したダイヤ浮島。チーム強化用。\n\n・エメラルド：中央遺跡（4基）。最強装備と交換。"}','{"text":"【コマンド一覧】\n\n・/bw_join <色>\nチームに参加します\n(red/blue/green/yellow)\n\n・/bw_shop\nショップ一覧を表示\n\n・/bw_buy <番号>\nアイテムや強化を購入"}','{"text":"【ホスト専用コマンド】\n\n・/bw_setup\nステージ建築と初期化\n\n・/bw_start\n試合開始\n\n・/bw_practice\n1人練習モード切替"}']}}}}]]
run("setblock 0 221 3 " .. book_nbt)
end
local function reset_upgrades_and_flags()
run("scoreboard objectives add bw_state dummy")
run("scoreboard players set #bed_red bw_state 1")
run("scoreboard players set #bed_blue bw_state 1")
run("scoreboard players set #bed_green bw_state 1")
run("scoreboard players set #bed_yellow bw_state 1")
run("scoreboard players set #ended bw_state 0")
for i = 1, #team_list do
local t = team_list[i]
run(string.format("scoreboard players set #upg_sharp_%s bw_state 0", t))
run(string.format("scoreboard players set #upg_prot_%s bw_state 0", t))
run(string.format("scoreboard players set #upg_haste_%s bw_state 0", t))
end
end
local function reset_to_lobby()
game.state = "lobby"
game.end_timer = -1
run("clear @a")
run("effect clear @a")
run("gamemode adventure @a")
run("tp @a 0 221 0")
end
local function do_setup()
run("tag @s add bw_admin")
run("gamerule sendCommandFeedback false")
run("gamerule commandBlockOutput false")
run("gamerule keepInventory false")
run("gamerule doMobSpawning false")
run("gamerule doDaylightCycle false")
run("time set day")
run("scoreboard objectives add bw_bal dummy")
run("scoreboard objectives add bw_alive dummy")
reset_upgrades_and_flags()
-- エリア全体を一括クリア（2回に分けて範囲制限を回避）
run("fill -60 188 -60 60 210 0 minecraft:air")
run("fill -60 188 1 60 210 60 minecraft:air")
run("fill -10 218 -10 10 226 10 minecraft:air")
-- 各島・ダイヤ島・中央島を建築
for i = 1, #team_list do
build_single_island(islands[team_list[i]])
end
build_diamond_islands()
build_mid_island()
-- ロビー
run("fill -6 220 -6 6 220 6 minecraft:quartz_block")
run("fill -6 221 -6 6 224 6 minecraft:glass outline")
run("fill -5 221 -5 5 224 5 minecraft:air")
place_rule_lectern()
ensure_teams()
reset_to_lobby()
chat.print("a[BedWars] 本格マップ（鍛冶場屋根・3層防衛ベッド・4ダイヤ島・中央遺跡）の建築が完了！")
chat.print("e/bw_join red でチーム参加、/bw_start で開始！（1人テストは /bw_practice）")
end
events.on("tick", function()
if game.wait_setup > 0 then
game.wait_setup = game.wait_setup - 1
if game.wait_setup == 0 then
do_setup()
game.wait_setup = -1
end
return
end
if game.state == "ending" then
if game.end_timer > 0 then
game.end_timer = game.end_timer - 1
if game.end_timer == 0 then
reset_to_lobby()
chat.print("e[BedWars] ロビーに戻りました。再戦するには /bw_setup を実行してください。")
end
end
return
end
if game.state ~= "running" then return end
game.ticks = game.ticks + 1
-- 1. 奈落判定
run("execute as @a[gamemode=survival] at @s if entity @s[y=-64,dy=214] run kill @s")
-- 2. チーム永続アップグレード適用 (1秒ごと)
if game.ticks % 20 == 0 then
for i = 1, #team_list do
local t = team_list[i]
run(string.format("execute if score #upg_sharp_%s bw_state matches 1 run enchant @a[team=bw_%s] minecraft:sharpness 1", t, t))
run(string.format("execute if score #upg_prot_%s bw_state matches 1 run enchant @a[team=bw_%s] minecraft:protection 1", t, t))
run(string.format("execute if score #upg_haste_%s bw_state matches 1 run effect give @a[team=bw_%s] minecraft:haste 5 0 true", t, t))
end
end
-- 3. ジェネレーター処理（鍛冶場・独立ダイヤ島・中央エメラルド4基）
if game.ticks % 40 == 0 then
for i = 1, #team_list do
local d = islands[team_list[i]]
run(string.format([[summon minecraft:item %d 197.5 %d {Item:{id:"minecraft:iron_ingot",count:1}}]], d.gx, d.gz))
end
end
if game.ticks % 120 == 0 then
for i = 1, #team_list do
local d = islands[team_list[i]]
run(string.format([[summon minecraft:item %d 197.5 %d {Item:{id:"minecraft:gold_ingot",count:1}}]], d.gx, d.gz))
end
end
if game.ticks % 600 == 0 then
for i = 1, #diamond_islands do
local di = diamond_islands[i]
run(string.format([[summon minecraft:item %d 197.5 %d {Item:{id:"minecraft:diamond",count:1}}]], di.x, di.z))
end
end
if game.ticks % 1200 == 0 then
for i = 1, #emerald_gens do
local eg = emerald_gens[i]
run(string.format([[summon minecraft:item %d 198.5 %d {Item:{id:"minecraft:emerald",count:1}}]], eg.x, eg.z))
end
end
-- 4. ベッド破壊チェック＆自動勝利判定 (1秒ごと)
if game.ticks % 20 == 0 then
for i = 1, #team_list do
local t = team_list[i]
local d = islands[t]
run(string.format([[execute if score #bed_%s bw_state matches 1 unless block %d 197 %d %s run title @a title {"text":"%sのベッドが破壊された！","color":"red"}]], t, d.hx, d.hz, d.bed, string.upper(t)))
run(string.format("execute if score #bed_%s bw_state matches 1 unless block %d 197 %d %s run spawnpoint @a[team=bw_%s] 0 221 0", t, d.hx, d.hz, d.bed, t))
run(string.format("execute if score #bed_%s bw_state matches 1 unless block %d 197 %d %s run tag @a[team=bw_%s] add bw_nobed", t, d.hx, d.hz, d.bed, t))
run(string.format("execute if score #bed_%s bw_state matches 1 unless block %d 197 %d %s run scoreboard players set #bed_%s bw_state 0", t, d.hx, d.hz, d.bed, t))
end
if (not game.practice) and game.ticks >= 100 then
run("scoreboard players set #teams_alive bw_alive 0")
for i = 1, #team_list do
local t = team_list[i]
run(string.format("execute if entity @a[team=bw_%s,gamemode=survival] run scoreboard players add #teams_alive bw_alive 1", t))
end
for i = 1, #team_list do
local t = team_list[i]
run(string.format([[execute if score #ended bw_state matches 0 if score #teams_alive bw_alive matches 1 if entity @a[team=bw_%s,gamemode=survival] run title @a title {"text":"%s チームの勝利！","color":"gold","bold":true}]], t, string.upper(t)))
end
run("execute if score #ended bw_state matches 0 if score #teams_alive bw_alive matches ..1 run tag @a add bw_match_ended")
run("execute if score #ended bw_state matches 0 if score #teams_alive bw_alive matches ..1 run scoreboard players set #ended bw_state 1")
end
end
if not game.practice and game.ticks >= 100 then
run("execute if entity @a[tag=bw_match_ended] run tag @a remove bw_match_ended")
end
end)
events.on("player_death", function(ev)
if game.state ~= "running" then return end
run("execute as @s[tag=bw_nobed] run gamemode spectator @s")
run([[execute as @s[tag=bw_nobed] run tellraw @s {"text":"[BedWars] ベッドがないため脱落しました！","color":"red"}]])
end)
commands.register("bw_practice", function(args)
game.practice = not game.practice
if game.practice then
chat.print("a[BedWars] 1人練習モードを ON にしました（自動勝利判定を無効化）。")
else
chat.print("e[BedWars] 1人練習モードを OFF にしました（通常の勝利判定が有効）。")
end
end, "Toggle solo practice mode")
commands.register("bw_setup", function(args)
if not world.exists() then return end
run("gamerule sendCommandFeedback false")
chat.print("e[BedWars] 本格マップ（自島鍛冶場・4ダイヤ島・中央遺跡）を建築中...")
run("tp @s 0 225 0")
game.wait_setup = 30
end, "Setup BedWars Arena (Admin)")
commands.register("bw_join", function(args)
local t = parse_arg(args)
if t == "" or not islands[t] then
chat.print("c使い方: /bw_join <red|blue|green|yellow>")
return
end
ensure_teams()
game.team = t
run("team join bw_" .. t .. " @s")
chat.print("a[BedWars] l" .. string.upper(t) .. " raチームに参加しました！")
end, "Join a BedWars team")
commands.register("bw_start", function(args)
if game.state == "idle" then
chat.print("c先に /bw_setup を実行してください。")
return
end
run([[execute unless entity @s[tag=bw_admin] run tellraw @s {"text":"[BedWars] このコマンドは管理者（ホスト）専用です！","color":"red"}]])
run("execute if entity @s[tag=bw_admin] run gamerule sendCommandFeedback false")
run("execute if entity @s[tag=bw_admin] run scoreboard objectives add bw_bal dummy")
run("execute if entity @s[tag=bw_admin] run scoreboard objectives add bw_alive dummy")
game.state = "running"
game.ticks = 0
reset_upgrades_and_flags()
run("execute if entity @s[tag=bw_admin] run tag @a remove bw_nobed")
run("execute if entity @s[tag=bw_admin] run tag @a remove bw_match_ended")
run("execute if entity @s[tag=bw_admin] run clear @a")
run("execute if entity @s[tag=bw_admin] run gamemode survival @a")
run("execute if entity @s[tag=bw_admin] run effect give @a minecraft:saturation 99999 1 true")
for i = 1, #team_list do
local t = team_list[i]
local d = islands[t]
run(string.format("execute if entity @s[tag=bw_admin] run tp @a[team=bw_%s] %d 197 %d %d 0", t, d.sx, d.sz, d.yaw))
run(string.format("execute if entity @s[tag=bw_admin] run spawnpoint @a[team=bw_%s] %d 197 %d", t, d.sx, d.sz))
end
run("execute if entity @s[tag=bw_admin] run give @a minecraft:wooden_sword 1")
run([[execute if entity @s[tag=bw_admin] run tellraw @a {"text":"[BedWars] 試合開始！敵のベッドを破壊しよう！","color":"gold","bold":true}]])
end, "Start BedWars match (Admin)")
commands.register("bw_shop", function(args)
chat.print("6=== BedWars ショップ (/bw_buy 番号 で購入) ===")
for i = 1, #shop_items do
local it = shop_items[i]
chat.print(string.format("e[%d] f%s 7- b%s %d個", i, it.name, it.cost_name, it.price))
end
end, "Open BedWars Shop")
commands.register("bw_buy", function(args)
local raw = parse_arg(args)
local id = tonumber(raw)
local it = shop_items[id]
if not it then
chat.print("c商品番号が正しくありません。/bw_shop で確認してください。")
return
end
run(string.format("execute store result score @s bw_bal run clear @s %s 0", it.cost_item))
run(string.format([[execute if score @s bw_bal matches ..%d run tellraw @s {"text":"[Shop] %sが足りません！（必要: %d個）","color":"red"}]], it.price - 1, it.cost_name, it.price))
for i = 1, #team_list do
local t = team_list[i]
local d = islands[t]
if it.give == "wool_16" then
run(string.format("execute if entity @s[team=bw_%s] if score @s bw_bal matches %d.. run give @s %s 16", t, it.price, d.wool))
elseif it.give == "upg_sharp" then
run(string.format("execute if entity @s[team=bw_%s] if score @s bw_bal matches %d.. run scoreboard players set #upg_sharp_%s bw_state 1", t, it.price, t))
run(string.format([[execute if entity @s[team=bw_%s] if score @s bw_bal matches %d.. run tellraw @a[team=bw_%s] {"text":"[Upgrade] チーム攻撃力強化（鋭さI）が解放されました！","color":"aqua"}]], t, it.price, t))
elseif it.give == "upg_prot" then
run(string.format("execute if entity @s[team=bw_%s] if score @s bw_bal matches %d.. run scoreboard players set #upg_prot_%s bw_state 1", t, it.price, t))
run(string.format([[execute if entity @s[team=bw_%s] if score @s bw_bal matches %d.. run tellraw @a[team=bw_%s] {"text":"[Upgrade] チーム防御力強化（ダメージ軽減I）が解放されました！","color":"aqua"}]], t, it.price, t))
elseif it.give == "upg_haste" then
run(string.format("execute if entity @s[team=bw_%s] if score @s bw_bal matches %d.. run scoreboard players set #upg_haste_%s bw_state 1", t, it.price, t))
run(string.format([[execute if entity @s[team=bw_%s] if score @s bw_bal matches %d.. run tellraw @a[team=bw_%s] {"text":"[Upgrade] チーム採掘速度上昇が解放されました！","color":"aqua"}]], t, it.price, t))
end
end
if it.give == "armor_chain" then
run(string.format("execute if score @s bw_bal matches %d.. run give @s minecraft:chainmail_boots 1", it.price))
run(string.format("execute if score @s bw_bal matches %d.. run give @s minecraft:chainmail_leggings 1", it.price))
elseif it.give == "armor_iron" then
run(string.format("execute if score @s bw_bal matches %d.. run give @s minecraft:iron_boots 1", it.price))
run(string.format("execute if score @s bw_bal matches %d.. run give @s minecraft:iron_leggings 1", it.price))
elseif it.give == "armor_diamond" then
run(string.format("execute if score @s bw_bal matches %d.. run give @s minecraft:diamond_boots 1", it.price))
run(string.format("execute if score @s bw_bal matches %d.. run give @s minecraft:diamond_leggings 1", it.price))
elseif it.give ~= "wool_16" and not string.find(it.give, "^upg_") then
run(string.format("execute if score @s bw_bal matches %d.. run give @s %s", it.price, it.give))
end
run(string.format([[execute if score @s bw_bal matches %d.. run tellraw @s {"text":"[Shop] %s を購入しました！","color":"green"}]], it.price, it.name))
run(string.format("execute if score @s bw_bal matches %d.. run clear @s %s %d", it.price, it.cost_item, it.price))
end, "Buy item from shop")
commands.register("bw_reset", function(args)
run([[execute unless entity @s[tag=bw_admin] run tellraw @s {"text":"[BedWars] このコマンドは管理者（ホスト）専用です！","color":"red"}]])
run("execute if entity @s[tag=bw_admin] run clear @a")
run("execute if entity @s[tag=bw_admin] run effect clear @a")
run("execute if entity @s[tag=bw_admin] run gamemode adventure @a")
run("execute if entity @s[tag=bw_admin] run tp @a 0 221 0")
run([[execute if entity @s[tag=bw_admin] run tellraw @a {"text":"[BedWars] 試合をリセットしてロビーへ戻りました。","color":"yellow"}]])
end, "Reset BedWars match (Admin)")
chat.print("b[BedWars Ultimate v4.0.0] 読み込み完了！ /bw_setup で本格ステージを建築します。")
