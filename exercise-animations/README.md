# Exercise animations

One body, one style, one short description per exercise. Blender draws the pictures.

## Install once
Needs Python 3.13 (Blender's Python package asks for exactly that version). On a Mac: `brew install python@3.13`.

    python3.13 -m venv .venv
    .venv/bin/pip install -r requirements.txt

## Use
    .venv/bin/python make.py --check                 solve and check every exercise, seconds each, no drawing
    .venv/bin/python make.py                         the loop: draws every exercise to out/<name>.mp4
    .venv/bin/python make.py squat                   one exercise
    .venv/bin/python make.py --app                   the loop for the app: draws at 720 pixels and puts every clip into ios/App/Clips
    .venv/bin/python make.py --app --mistakes        the common mistakes for the app; lat_pd--lean is one of them
    .venv/bin/python make.py --still 0 1 --size 480  start and end pictures only

After `--app`, run the app from Xcode: it shows the clips that are there and pictures for the rest.
It can be stopped and started again. Only exercises whose movement or look changed are drawn again.
A graphics card (also Apple's) is used when Blender finds one.

## Where to change things
| What | Where | Affects |
|---|---|---|
| Colours, shorts length, background, size | `look.json` | all exercises |
| How the body looks: `face` (0 plain head, 1 full face), `muscle_relief` (1 = as sculpted, 0 = smooth), `bulge` (muscles swell when their joint shortens them), `swell_mm` (working muscle), `groove_shade` | `look.json` | all exercises |
| Light: `lights` (strength, size, colour), `light_places`, `rim_light` (outline), `edge_light` (line around working muscles), `muscle_light`, `glow` (soft light around everything bright) | `look.json` | all exercises |
| Shape of every single muscle | `assets/sculpt.npz`, made by `prepare/sculpt.py` | all exercises |
| How the rest of the body joins in: shoulder blades, back, hips, knees | `kit/human.py`; less of it for one exercise in `kit/calm.json` (0 to 1) | all exercises |
| Rhythm: quick start, slower end | `SKEW` in `kit/solve.py` | all exercises |
| How the hands close around a handle | `figure` in `kit/move.py` | all exercises |
| Build of the body (45 numbers) | `shape.npy`, made by `prepare/shape.py` from body measurements | all exercises |
| Which muscle is where | `assets/muscles.npz`, made by `prepare/align.py`, `prepare/label.py` and `prepare/back.py` | all exercises |
| How machines are built: frame, weight tower, cable column, seat, pads | `kit/machines.py` | every exercise on that machine |
| The moving arms of machines: where they turn, how long they are | `ARMS` in `kit/levers.py` | every exercise on that machine: hands follow the arm |
| How a tube, pad, roller or plate looks | `kit/shapes.py`; colours `frame`, `iron`, `cover`, `grip`, `pad`, `steel` in `look.json` | all equipment |
| Movement, equipment, camera, muscles, tempo | one function in `kit/exercises.py` | that exercise and its variants |
| Variants with another weight, grip or stance | one line in `kit/library.py` | that exercise |
| Yoga, stretches, floor work, Olympic lifts, bands, balls, cardio | one line in `kit/more.py` | that exercise |
| Common mistakes: movement, muscles that take over, red rings, and their colours (`LOOK`) | `kit/mistakes.py`; the texts are in `ios/App/Resources/ExerciseMistakes.json` | that mistake |
| Which ids share a clip | `SAME` in `kit/library.py` | |

## Add an exercise
Copy the most similar function in `kit/exercises.py`, change the numbers, run `make.py --check <name>`.
The check reports hands or feet that miss their place, equipment (bars, pads, benches, boxes) or arms inside the body, feet below the floor,
a rounded back, shrugged shoulders, a trunk that gets too wide, and jumps. Then look at `--still 0 0.5 1`.
Names are the exercise ids of the app, except `standing_db_ohp` and `barbell_curl`, which stand for ids in the extended list (see `SAME`). Ready-made parts for machines are in `kit/machines.py`: `seat`, `backed`, `cabinet` (weight tower), `stack` and `pulley` (cable station), `T` and `R` (bent square and round tubes); `at('back:lo:hi:width')` is a pad that fits the back. A gear function there replaces the one of the same name in `kit/exercises.py`.
A machine comes first and the figure second: `ARMS` gives an arm a fixed axle and length, the exercise puts the hands at `ARMS[...].hold(k)`, and the drawing turns the same arm with `put`. `kit/touch.py` checks equipment against equipment: bars through pads or posts, cables inside a frame, steel that changes its length.

An exercise says where hands, feet and hips go. `kit/human.py` then lets the body join in: on a free pull the hands may reach further than written, and a hanging body hangs lower; the check compares places before that.
It does not judge technique: that needs a person's eye.
For one side at a time add `one_sided=True`: `g` is then the left side and `g.r` the right side. `side='l'` colours only the working side.
Movements that go round, such as walking, use `cycle=` (seconds) and `even(k)` as their clock.

### Positions from directions
`kit/more.py` describes a body by where its parts point, which is easier than places for stretches and floor work:

    pose('some-id', dict(up=(0,1,0), l=dict(T=(0,-1,0), S=(0,-1,0))), to=dict(...))

The start comes first, `to` says what is different at the end, `via` adds positions on the way and `loop` makes a movement that goes round.
Without `to` the figure holds the position and breathes. All words are explained at the top of `kit/pose.py`.
`G=('l_foot',(x,y,z))` lets a hand hold a foot, shin, thigh or the head, and `K=` puts a foot against the other leg.
`on='hands knees toes'` names what lies on the floor: `kit/ground.py` then bends the joints a little until all of it really touches and nothing goes through the floor. The lists `ON` and `REST` at the end of `kit/more.py` hold it for most floor work.
A few movements have wider limits because they were checked by eye: `near` (mm a hand, foot or hip may be from its place), `touch` (mm something may press into the body).
`quick=100` allows faster movement before the kit smooths it (62 mm from one pose to the next is normal).
`kit/pace.json` gives long ways more time than short ones. After changing the positions of an exercise a lot, measure it again: `.venv/bin/python prepare/pace.py some-id`.
`room=1.2` puts the camera further away, for large machines.

## What is there
All 100 exercises of the main catalogue and all 620 of the extended list (`repdb-...`). Some share a clip.
Every run writes `out/ids.json`, which says for each app id which file shows it.

## Credits (must stay with the clips)
- Body: MHR, Momentum Human Rig, Meta Platforms, Apache License 2.0 (`assets/LICENSE-MHR.txt`). Changed: athletic build, only a hint of a face.
- Muscle map and muscle shapes derived from BodyParts3D, (c) The Database Center for Life Science licensed under CC Attribution-Share Alike 2.1 Japan.
