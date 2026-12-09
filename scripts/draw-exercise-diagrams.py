"""Build the two original position diagrams for each unillustrated floor or chair movement."""
import base64
import io
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
PACK = ROOT / "src/server/guide-media.json"
NAVY = "#24465a"
BLUE = "#368dae"
SKIN = "#e1a980"
CHAIR = "#8299a2"


def draw_pose(exercise, peak):
    image = Image.new("RGB", (640, 480), "#dbf2fa")
    draw = ImageDraw.Draw(image)

    def stroke(points, width, color):
        points = [(x * 2, y * 2) for x, y in points]
        draw.line(points, fill=color, width=width * 2, joint="curve")
        for x, y in points:
            draw.ellipse((x-width, y-width, x+width, y+width), fill=color)

    def head(x, y):
        draw.ellipse((2*x-25, 2*y-25, 2*x+25, 2*y+25), fill=SKIN)

    if exercise == "prone_w":
        # Overhead view. The offset shadow signals the hands lifting off the floor.
        stroke([(149, 140), (144, 212)], 14, NAVY)
        stroke([(171, 140), (176, 212)], 14, NAVY)
        stroke([(160, 92), (160, 141)], 34, BLUE)
        head(160, 62)
        for side in (-1, 1):
            arm = [(160+side*15, 90), (160+side*48, 110), (160+side*70, 76)]
            stroke([(x+2, y+(10 if peak else 2)) for x, y in arm], 10, "#a9c9d4")
            stroke(arm, 10, SKIN)
    else:
        stroke([(22, 194), (298, 194)], 2, CHAIR)
        if exercise == "chair_squat":
            stroke([(90, 188), (90, 137), (150, 137), (150, 188)], 5, CHAIR)
            stroke([(90, 137), (86, 89)], 5, CHAIR)
            hip, shoulder, knee = ((172, 109), (175, 65), (176, 150)) if peak else ((135, 127), (146, 87), (180, 132))
            stroke([hip, knee, (177, 185), (194, 188)], 12, NAVY)
            stroke([hip, shoulder], 21, BLUE)
            stroke([shoulder, (shoulder[0]+17, shoulder[1]+23), (shoulder[0]+25, shoulder[1]+10)], 8, SKIN)
            head(shoulder[0]+5, shoulder[1]-21)
        elif exercise == "heel_dig_bridge":
            hip = (145, 142 if peak else 181)
            stroke([(77, 180), hip], 19, BLUE)
            stroke([hip, (193, 113), (234, 185), (246, 171)], 13, NAVY)
            stroke([(79, 182), (117, 188)], 8, SKIN)
            head(56, 181)
        else:
            shoulder = (100, 157 if peak else 180)
            stroke([(167, 183), (223, 184), (269, 186)], 12, NAVY)
            stroke([(163, 182), shoulder], 18, BLUE)
            stroke([shoulder, (125, shoulder[1]+10), (152, shoulder[1]+12)], 8, SKIN)
            head(78, shoulder[1]-3)
    output = io.BytesIO()
    image.save(output, format="WEBP", quality=88)
    return base64.b64encode(output.getvalue()).decode("ascii")


if __name__ == "__main__":
    pack = json.loads(PACK.read_text())
    for exercise in ("prone_w", "chair_squat", "heel_dig_bridge", "prone_back_extension"):
        for frame in range(2):
            pack[f"/guide-media/diagram-{exercise}-{frame}.webp"] = draw_pose(exercise, frame)
    PACK.write_text(json.dumps(pack, separators=(",", ":")) + "\n")
