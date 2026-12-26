"""Copy licensed game inputs from the local archive, never the demo projects."""
from pathlib import Path
import json, shutil

root = Path(__file__).resolve().parents[1]
src = root / "LocalAssets/02-Farm-and-Village/art/Farm_Village_Pack"
rail = root / "LocalAssets/07-RAILYARD-Free-Demo/art/pixelmerchant_railyard_demo"
dst = root / "game/art"
dst.mkdir(exist_ok=True)
for source, name in [(src / "tiles/spring.png","spring.png"), (src / "tiles/house.png","house.png"),
                     (rail / "sprites/track/ry_track_straight_ew_16.png","rail.png"),
                     (src / "LICENSE.txt","Guidry.txt"), (rail / "LICENSE.txt","PixelMerchant.txt")]:
    shutil.copyfile(source, dst / name)
meta = {}
for item in json.loads((src / "farm_village.json").read_text())["sprites"]:
    key = item["name"]
    if item["file"].startswith("props/") or key.startswith(("chicken_","cat_")):
        shutil.copyfile(src / item["file"], dst / (key + ".png"))
        meta[key] = [*item["origin"], item["frames"], item["fps"]]
for key in ("small","medium","large"):
    name = f"shadow_{key}.png"
    shutil.copyfile(src / "light" / name, dst / name)
(dst / "sizes.json").write_text(json.dumps(meta,indent=1))

# Chapter 1: dialogue UI only. Character art is in game/cast.
villagers = root / "LocalAssets/03-Villagers-Portraits/art/VillagersPortraits"
shutil.copyfile(villagers/"LICENSE.txt", dst/"Villagers.txt")
for theme in ("parchment", "wood", "night"):
    folder = villagers/"06_Dialogue_UI"/theme
    shutil.copyfile(next(folder.glob("textbox_9slice*")),dst/(theme+".png"))
    shutil.copyfile(next(folder.glob("portrait_slot*")),dst/(theme+"_frame.png"))
shutil.copyfile(villagers/"04_Portrait_Frames/frame_wood_56x56_with_bg.png",dst/"portrait.png")
