How the shared body build and muscle map were made, once. Kept for reference: align.py needs the older anatomy project to run.
sculpt.py and back.py run after label.py. sculpt.py reads the same aligned anatomy as label.py, from prepare/aligned.npz, which is too big to keep here; its result, assets/sculpt.npz, stays valid when the build of the body changes.
