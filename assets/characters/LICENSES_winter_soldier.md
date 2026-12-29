# Ассеты этапа 1 (голова winter_soldier_stage1.glb)

- Базовая сетка головы base.obj (hm08), морф-таргеты лица, маски губ/ушей: MPFB2 v2.0.18, https://github.com/makehumancommunity/mpfb2 — ассеты CC0 1.0 (LICENSE.ASSETS.md). Код MPFB (GPLv3) не использовался, файлы прочитаны собственным скриптом.
- Текстуры кожи young_caucasian_male и young_caucasian_male2, глаза high-poly + текстура brown_eye, брови eyebrow012 (запечены в текстуру кожи): makehuman_system_assets_cc0.zip, https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html — CC0 1.0.
- Шапка, очки, шарф-труба, вязка, щетина, волосы на текстуре, карты нормалей и шероховатости: созданы процедурно скриптом build.py, сторонних ассетов нет.
- Тело, скелет и анимации: исходный mixamo_character_work.glb пользователя, без изменений.
- Только для освещения рендеров: встроенная в Blender HDRI studio.exr (CC0, Poly Haven); в GLB не входит.

# Ассеты этапа 2 (одежда и снаряжение, winter_soldier_stage2.glb)

- Всё перечисленное выше для головы сохраняется без изменений.
- Геометрия, UV и веса куртки, штанов, ботинок и перчаток, скелет и анимации: исходный mixamo_character_work.glb пользователя. Исходные карты нормалей и шероховатости (Ch20_1001_Normal) использованы как основа новых карт; права на них те же, что на исходную модель.
- Текстуры одежды (цвет, шероховатость, дополнения к нормалям, нашивки со снежинкой): созданы процедурно скриптом body.py, сторонних ассетов нет.
- Геометрия и текстуры капюшона, разгрузки, подсумков, рюкзака, наколенников и накладных карманов: созданы процедурно скриптом gear.py, сторонних ассетов нет.
- Текстуры ambientCG и Poly Haven не использовались. Встроенная в Blender HDRI studio.exr (CC0, Poly Haven) нужна только для освещения рендеров и в GLB не входит.


# Этап 3 (упрощение сетки, winter_soldier_stage3.glb)

- Новых ассетов нет: все текстуры, материалы, скелет и анимации взяты из этапа 2 без изменений. Лицензии перечислены выше.
- Геометрия ботинок, перчаток, куртки, штанов, капюшона, кожи лица, глаз и внутреннего воротника упрощена скриптом build.py с помощью библиотеки meshoptimizer 1.3.0 (MIT, Arseny Kapoulkine). Код библиотеки в GLB не входит.

## Stage 4
"Throw" animation: authored procedurally for this project (stage4/anim.py), starting and ending on the first frame of the existing Idle clip. No third-party mocap used.
