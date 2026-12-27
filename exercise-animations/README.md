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
    .venv/bin/python make.py --still 0 1 --size 480  start and end pictures only

After `--app`, run the app from Xcode: it shows the clips that are there and pictures for the rest.
It can be stopped and started again. Only exercises whose movement or look changed are drawn again.
A graphics card (also Apple's) is used when Blender finds one.

## Where to change things
| What | Where | Affects |
|---|---|---|
| Colours, shorts length, background, size | `look.json` | all exercises |
| How real the body looks: `face` (0 plain head, 1 full face), `muscle_relief_mm`, `swell_mm` (working muscle), `groove_shade` | `look.json` | all exercises |
| How the hands close around a handle | `figure` in `kit/move.py` | all exercises |
| Build of the body (45 numbers) | `shape.npy`, made by `prepare/shape.py` from body measurements | all exercises |
| Which muscle is where | `assets/muscles.npz`, made by `prepare/align.py` and `prepare/label.py` | all exercises |
| Movement, equipment, camera, muscles, tempo | one function in `kit/exercises.py` | that exercise and its variants |
| Variants with another weight, grip or stance | one line in `kit/library.py` | that exercise |
| Which ids share a clip | `SAME` in `kit/library.py` | |

## Add an exercise
Copy the most similar function in `kit/exercises.py`, change the numbers, run `make.py --check <name>`.
The check reports hands or feet that miss their place, equipment or arms inside the body, feet below the floor,
a rounded back, shrugged shoulders, a trunk that gets too wide, and jumps. Then look at `--still 0 0.5 1`.
Names are the exercise ids of the app, except `standing_db_ohp` and `barbell_curl`, which stand for ids in the extended list (see `SAME`). Ready-made parts for machines: `seat`, `levers`, `handles`, `post`, `stack`, `at('back:lo:hi:width')` for a pad that fits the back.
It does not judge technique: that needs a person's eye.
For one side at a time add `one_sided=True`: `g` is then the left side and `g.r` the right side. `side='l'` colours only the working side.
Movements that go round, such as walking, use `cycle=` (seconds) and `even(k)` as their clock.

## What is there
All 100 exercises of the main catalogue and 250 of the 620 of the extended list (`repdb-...`).
Every run writes `out/ids.json`, which says for each app id which file shows it.
Still missing: stretches and yoga, Olympic lifts, cardio, rings and TRX, more abdominal exercises, most band exercises.

## Credits (must stay with the clips)
- Body: MHR, Momentum Human Rig, Meta Platforms, Apache License 2.0 (`assets/LICENSE-MHR.txt`). Changed: athletic build, only a hint of a face.
- Muscle map derived from BodyParts3D, (c) The Database Center for Life Science licensed under CC Attribution-Share Alike 2.1 Japan.
