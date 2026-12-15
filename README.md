# Школьник (Last-Bell)

Открытый мир на Godot 4.3 (GDScript). GTA-лайт + RPG + симулятор жизни.
Платформы: Windows, Android. Бюджет 0. Сборка через GitHub Actions.

## Запуск

1. Открыть `project.godot` в Godot 4.3.
2. F5 — главное меню. «Сюжет» → загрузка → мир.
3. Первый запуск импортирует ассеты (`.glb`, `.fbx`, `.wav`, `.hdr`).

## Управление

| Клавиша | Действие |
|---|---|
| WASD | Движение |
| Мышь | Камера |
| Space | Прыжок |
| Shift | Спринт (тратит стамину) |
| Ctrl | Присед / слайд на бегу |
| E | Взаимодействие / подобрать / войти |
| F | Использовать предмет / выйти из машины |
| G | Выбросить предмет |
| R | Перезарядка |
| Tab (удержание) | Колесо оружия (замедление, выбор слота) |
| 1–9 | Быстрые слоты инвентаря |
| Колесо мыши | Переключение слотов |
| V | Вид FPS / TPS |
| P | Телефон |
| Z | Курить |
| X | Есть |
| C | Пить |
| B | Сидеть |
| N | Спать |
| M | Танцевать |
| T | Говорить |
| Y | Махать |
| U | Указывать |
| I | Смех |
| O | Плакать |
| H | Испуг |
| J | На коленях |
| K | Молиться |
| L | Хлопать |
| , (запятая) | Радоваться |
| . (точка) | Телефон (анимация) |
| ; (точка с запятой) | Запугивать |
| ESC | Пауза / освободить мышь |

## Структура проекта

project.godot
export_presets.cfg
.github/workflows/build.yml
README.md
 
scenes/
boot/boot.tscn
ui/
main_menu.tscn
settings_menu.tscn
multiplayer_menu.tscn
phone.tscn
phone_overlay.tscn
pause_menu.tscn
world/
main.tscn
weather_particles.tscn
player/player.tscn
npc/
npc.tscn
police_officer.tscn
vehicles/vehicle.tscn
interiors/
shop.tscn
cafe.tscn
bank.tscn
hospital.tscn
police.tscn
 
scripts/
core/
game.gd
time_manager.gd
scene_router.gd
save_manager.gd
settings_manager.gd
boot.gd
pause_menu.gd
player/
player_controller.gd
hand_holder.gd
weapon_wheel.gd
inventory_quickkeys.gd
use_handler.gd
death_handler.gd
action_animations.gd
items/
item_data.gd
food_data.gd
medkit_data.gd
clothing_data.gd
inventory.gd
container.gd
weapon_data.gd
weapon_pistol.gd
weapon_rifle.gd
weapon_shotgun.gd
weapon_holder.gd
shell_pool.gd
item_pickup.gd
item_world.gd
test_weapon.gd
test_food.gd
npc/
npc.gd
npc_spawner.gd
police_officer.gd
police_dispatch.gd
vehicles/
vehicle_data.gd
vehicle_presets.gd
vehicle.gd
vehicle_seat.gd
vehicle_camera.gd
vehicle_leave.gd
fuel_station.gd
repair_station.gd
vehicle_spawner.gd
police_chase.gd
vehicle_manager.gd
school/
schedule_data.gd
school_manager.gd
school_zone.gd
jobs/
job_data.gd
job_presets.gd
job_manager.gd
phone/
phone_data.gd
phone_manager.gd
social/
social_data.gd
social_manager.gd
net/
net_manager.gd
fx/
particle_fx.gd
vehicle_dust.gd
muzzle_flash_light.gd
animation_controller.gd
interaction/
interactable.gd
interact_detector.gd
auto_door.gd
interior_portal.gd
interior_exit.gd
door_with_hand.gd
condition_gate.gd
elevator.gd
staircase.gd
interior_npc.gd
interior_generator.gd
stove.gd
bed.gd
wardrobe.gd
world/
world.gd
day_night_cycle.gd
district_data.gd
district_manager.gd
world_generator.gd
district_props.gd
street_light.gd
nature_scatter.gd
prop_scatter.gd
ground_decals.gd
water_body.gd
material_setup.gd
sky_controller.gd
fog_controller.gd
ui/
hud_clock.gd
hud_interact.gd
hud_inventory.gd
hud_wanted.gd
hud_weapon.gd
hud_vehicle.gd
hud_school.gd
hud_vitals.gd
hud_minimap.gd
main_menu.gd
settings_menu.gd
multiplayer_menu.gd
phone_ui.gd
 
assets/
models/
nature/
city/
furniture/
characters/
vehicles/
weapons/
audio/sfx/
anims/
textures/
loading/
ui/icons/


## Чек-лист ассетов

- `assets/models/nature/`: `tree_pine.glb`, `tree_oak.glb`, `tree_default.glb`, `rock_large.glb`, `rock_small.glb`, `bush.glb`, `grass.glb`, `grass_large.glb`, `flower.glb`
- `assets/models/city/`: `bench.glb`, `trash.glb`, `mailbox.glb`, `phone_booth.glb`, `sign.glb`, `planter.glb`, `streetlight.glb`
- `assets/models/furniture/`: `bed.glb`, `stove.glb`, `sofa.glb`, `table.glb`, `chair.glb`
- `assets/models/characters/`: `character_male.glb`, `character_female.glb`, `character_child.glb`, `character_old.glb`
- `assets/models/vehicles/`: `sedan.glb`, `sport.glb`, `truck.glb`, `police.glb`
- `assets/anims/`: `idle.fbx`, `walking.fbx`, `running.fbx`, `jump.fbx`, `death.fbx`, `shoot_rifle.fbx`, `shoot_pistol.fbx`, `reload.fbx`, `smoke.fbx`, `eat.fbx`, `drink.fbx`, `sit.fbx`, `sit_chair.fbx`, `lie.fbx`, `sleep.fbx`, `dance.fbx`, `dance_hiphop.fbx`, `talk.fbx`, `wave.fbx`, `point.fbx`, `laugh.fbx`, `cry.fbx`, `scared.fbx`, `intimidated.fbx`, `kneel.fbx`, `pray.fbx`, `clap.fbx`, `cheer.fbx`, `pickup.fbx`, `throw.fbx`, `push.fbx`, `pull.fbx`, `open_door.fbx`, `open_car.fbx`, `enter_car.fbx`, `exit_car.fbx`, `drive_idle.fbx`, `drive_turn.fbx`, `fall_ragdoll.fbx`, `cover_idle.fbx`, `cover_shoot.fbx`, `hit.fbx`, `block.fbx`, `punch.fbx`, `kick.fbx`, `melee_idle.fbx`, `crouch_idle.fbx`, `crouch_walk.fbx`, `slide.fbx`, `climb.fbx`, `vault.fbx`, `jogging.fbx`, `sprinting.fbx`, `fall.fbx`, `land.fbx`, `cover_idle.fbx`, `death_back.fbx`
- `assets/audio/sfx/`: `step_walk_1.wav` … `step_walk_3.wav`, `gunshot_pistol.wav`, `gunshot_rifle.wav`, `gunshot_shotgun.wav`, `reload_pistol.wav`, `empty_click.wav`, `engine_idle.wav`, `car_crash.wav`, `car_horn.wav`, `siren.wav`, `punch_hit.wav`, `body_fall.wav`, `glass_break.wav`, `city_ambience.wav`, `door_open.wav`, `door_close.wav`, `cash_register.wav`, `ui_click.wav`, `ui_hover.wav`, `pickup_coin.wav`, `wind_loop.wav`, `rain_loop.wav`
- `assets/textures/`: `sky_panorama.hdr`, `water_normal.png`, `concrete_diffuse.png`, `concrete_normal.png`, `asphalt_diffuse.png`

## Сборка

Пуш в `main` → GitHub Actions → `shkolnik-windows` (.exe) и `shkolnik-android` (.apk) в Artifacts.

В **Settings → Actions → General → Workflow permissions** должно стоять **Read and write permissions**.

## Сохранения

`user://saves/slot_0.json` … `slot_3.json`. Автосейв — сон на кровати (слот 0). Настройки — `user://settings.json`.

## Мультиплеер

Меню → Мультиплеер → «Создать комнату» (6-значный код) или «Присоединиться» по коду. До 4 игроков, синхронизация позиций 20 Гц.
