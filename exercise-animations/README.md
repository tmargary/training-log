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
    .venv/bin/python make.py --still 0 1 --size 480  start and end pictures only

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
| Movement, equipment, camera, muscles, tempo | one function in `kit/exercises.py` | that exercise |

## Add an exercise
Copy the most similar function in `kit/exercises.py`, change the numbers, run `make.py --check <name>`.
The check reports hands or feet that miss their place, equipment or arms inside the body, feet below the floor,
a rounded back, shrugged shoulders, a trunk that gets too wide, and jumps. Then look at `--still 0 0.5 1`.
Names are the exercise ids of the app, except `standing_db_ohp` and `barbell_curl`, which its built-in catalogue does not have. Ready-made parts for machines: `seat`, `levers`, `handles`, `post`, `stack`, `at('back:lo:hi:width')` for a pad that fits the back.
It does not judge technique: that needs a person's eye.
Left and right move alike for now; lunges and one-arm exercises need an extension of `kit/solve.py`.

## Credits (must stay with the clips)
- Body: MHR, Momentum Human Rig, Meta Platforms, Apache License 2.0 (`assets/LICENSE-MHR.txt`). Changed: athletic build, only a hint of a face.
- Muscle map derived from BodyParts3D, (c) The Database Center for Life Science licensed under CC Attribution-Share Alike 2.1 Japan.
