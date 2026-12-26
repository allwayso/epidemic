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
    if item["file"].startswith("props/") or key.startswith(("farmer_walk_", "farmer_idle_","chicken_","cat_")):
        shutil.copyfile(src / item["file"], dst / (key + ".png"))
        meta[key] = [*item["origin"], item["frames"], item["fps"]]
for key in ("small","medium","large"):
    name = f"shadow_{key}.png"
    shutil.copyfile(src / "light" / name, dst / name)
(dst / "sizes.json").write_text(json.dumps(meta,indent=1))

# Chapter 1: dialogue UI, portraits and matching villager sprites.
villagers = root / "LocalAssets/03-Villagers-Portraits/art/VillagersPortraits"
shutil.copyfile(villagers/"LICENSE.txt", dst/"Villagers.txt")
for theme in ("parchment", "wood", "night"):
    folder = villagers/"06_Dialogue_UI"/theme
    shutil.copyfile(next(folder.glob("textbox_9slice*")),dst/(theme+".png"))
    shutil.copyfile(next(folder.glob("portrait_slot*")),dst/(theme+"_frame.png"))
for role, model in dict(xiao="twin_girl", ma="florist", he="bakers_apprentice", chen="grandpa", zhou="mechanic", xu="nurse", me="player").items():
    for mood in ("neutral", "happy", "surprised","thinking"):
        shutil.copyfile(villagers/"03_Portraits"/model/"single"/f"{model}_{mood}.png",dst/f"{role}_{mood}.png")
    if role != "me":
        for state in ("idle_down_2f","walk_up_4f","walk_down_4f"):
            shutil.copyfile(villagers/"01_Villagers"/model/"_strips"/f"{model}_{state}.png",dst/f"{role}_{state}.png")

shutil.copyfile(villagers/"04_Portrait_Frames/frame_wood_56x56_with_bg.png",dst/"portrait.png")
