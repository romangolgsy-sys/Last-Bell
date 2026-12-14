# Школьник — открытый мир на Godot 4.3

GTA-лайт с RPG и симулятором жизни. Платформы: Windows, Android. Бюджет 0, сборка через GitHub Actions.

## Структура

project.godot
export_presets.cfg
.github/workflows/build.yml
scenes/
boot/boot.tscn
ui/main_menu.tscn, settings_menu.tscn, multiplayer_menu.tscn, phone.tscn, phone_overlay.tscn, pause_menu.tscn
world/main.tscn, weather_particles.tscn
player/player.tscn
npc/npc.tscn, police_officer.tscn
vehicles/vehicle.tscn
interiors/shop.tscn, cafe.tscn, bank.tscn, hospital.tscn, police.tscn
scripts/
core/       game.gd, time_manager.gd, scene_router.gd, save_manager.gd, settings_manager.gd, boot.gd, pause_menu.gd
player/     player_controller.gd, hand_holder.gd, weapon_wheel.gd, inventory_quickkeys.gd, use_handler.gd, death_handler.gd
items/      item_data.gd, food_data.gd, medkit_data.gd, clothing_data.gd, inventory.gd, container.gd, weapon_data.gd, weapon_pistol.gd, weapon_rifle.gd, weapon_shotgun.gd, weapon_holder.gd, shell_pool.gd, item_pickup.gd, item_world.gd, test_weapon.gd, test_food.gd
npc/        npc.gd, npc_spawner.gd, police_officer.gd, police_dispatch.gd
vehicles/   vehicle_data.gd, vehicle_presets.gd, vehicle.gd, vehicle_seat.gd, vehicle_camera.gd, vehicle_leave.gd, fuel_station.gd, repair_station.gd, vehicle_spawner.gd, police_chase.gd, vehicle_manager.gd
school/     schedule_data.gd, school_manager.gd, school_zone.gd
jobs/       job_data.gd, job_presets.gd, job_manager.gd
phone/      phone_data.gd, phone_manager.gd
social/     social_data.gd, social_manager.gd
net/        net_manager.gd
fx/         particle_fx.gd, vehicle_dust.gd, muzzle_flash_light.gd
interaction/ interactable.gd, interact_detector.gd, auto_door.gd, interior_portal.gd, interior_exit.gd, door_with_hand.gd, condition_gate.gd, elevator.gd, staircase.gd, interior_npc.gd, interior_generator.gd, stove.gd, bed.gd, wardrobe.gd
world/      world.gd, day_night_cycle.gd, district_data.gd, district_manager.gd, world_generator.gd, district_props.gd, street_light.gd, nature_scatter.gd, prop_scatter.gd, ground_decals.gd, water_body.gd, material_setup.gd, sky_controller.gd, fog_controller.gd
ui/         hud_clock.gd, hud_interact.gd, hud_inventory.gd, hud_wanted.gd, hud_weapon.gd, hud_vehicle.gd, hud_school.gd, hud_vitals.gd, hud_minimap.gd, main_menu.gd, settings_menu.gd, multiplayer_menu.gd, phone_ui.gd
assets/
models/nature/, city/, furniture/, characters/, vehicles/, weapons/
audio/sfx/
textures/
loading/
ui/icons/


## Запуск

1. Открой проект в Godot 4.3 (`project.godot`).
2. F5 — главное меню. «Сюжет» → загрузка → мир.

Управление: WASD — движение, мышь — камера, Space — прыжок, Shift — спринт, Ctrl — присед/слайд, E — взаимодействие, F — использовать/выйти из машины, G — выбросить, R — перезарядка, Tab — колесо оружия, V — вид FPS/TPS, P — телефон, 1–9 — слоты, ESC — пауза.

## Сборка

Пуш в `main` → GitHub Actions → артефакты `shkolnik-windows` и `shkolnik-android`. В `Settings → Actions → General` включи **Read and write permissions**.

## Ассеты

- Модели: poly.pizza / quaternius.com / kenney.nl
- Звуки: freesound.org (CC0/CC-BY)
- Текстуры/панорамы: polyhaven.com
- Анимации: mixamo.com

Все пути и имена — в инструкциях по каждому паку (в истории чата).
