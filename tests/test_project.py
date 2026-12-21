"""Статические инварианты исходников, упаковки и протокола наблюдателя."""
from pathlib import Path
import re
from hashlib import sha256
import struct
import tempfile
import unittest

from tools.build import ADDON, ROOT, VERSION, stage
from tools.observer import compare

FUNCTIONS = ADDON / "functions"
CONFIG = (ADDON / "config.cpp").read_text(encoding="utf-8")
SQF = {f.stem[3:]: f.read_text(encoding="utf-8") for f in FUNCTIONS.glob("fn_*.sqf")}


class Project(unittest.TestCase):
    def test_registration_and_paths(self):
        self.assertTrue(SQF)
        declarations = CONFIG.split("class main {", 1)[1].split("\n        };", 1)[0]
        self.assertCountEqual(re.findall(r"class\s+(\w+)\s*\{", declarations), SQF.keys())
        self.assertIn(r'file = "\x\amm\addons\main\functions";', declarations)
        self.assertEqual((ADDON / "$PBOPREFIX$").read_text().strip(), r"x\amm\addons\main")
        self.assertIn(VERSION, (ROOT / "mod.cpp").read_text(encoding="utf-8"))
        self.assertIn("class amm_main", CONFIG)
        for dep in ("cba_xeh", "cba_common", "cba_settings", "cba_keybinding"):
            self.assertIn(f'"{dep}"', CONFIG)
        for name in re.findall(r"\bamm_fnc_(\w+)", CONFIG + "\n".join(SQF.values())):
            if name != "slidePose":
                self.assertIn(name, SQF)
        self.assertIn('getVariable ["amm_fnc_slidePose",{false}]', SQF["pose"])

    def test_client_only(self):
        forbidden = re.compile(
            r"\b(?:remoteExec\w*|publicVariable\w*|setPos\w*|allowDamage|disableCollisionWith|"
            r"enableSimulation\w*|playMove\w*|switchMove|createUnit|selectPlayer|callExtension|"
            r"CBA_fnc_(?:global|remote|server|target|owner)\w+)\b", re.I)
        for file in ADDON.parent.rglob("*"):
            if "tests" in file.parts or file.suffix not in (".cpp", ".hpp", ".sqf", ".inc"):
                continue
            source = file.read_text(encoding="utf-8")
            if file == ROOT / "addons/animations/functions/fn_slidePose.sqf":
                self.assertIn("call amm_fnc_blocked", source)
                self.assertEqual(source.count("switchMove"), 1)
                source = source.replace("_unit switchMove [_move,0,[0.8,1] select _enter,false];", "")
            self.assertNotRegex(source, forbidden, str(file))
            for assignment in re.findall(r"\bsetVariable\s*\[([^\]]+)\]", source, re.I):
                self.assertEqual(assignment.count(","), 1, str(file))
        self.assertIn("_category, _value, 0] call CBA_fnc_addSetting", SQF["preInit"])
        self.assertIn("hasInterface", SQF["postInit"])
        self.assertNotIn("isServer", SQF["postInit"])
        for check in ("hasInterface", "player", "local _unit", "isPlayer", "isRemoteControlling"):
            self.assertIn(check, SQF["blocked"])

    def test_one_writer_and_cleanup(self):
        all_code = "\n".join(SQF.values())
        self.assertEqual(all_code.count(" setVelocity "), 1)
        self.assertEqual(all_code.count("call CBA_fnc_addPerFrameHandler"), 1)
        self.assertIn("call CBA_fnc_removePerFrameHandler", SQF["shutdown"])
        self.assertIn("call amm_fnc_blocked", SQF["apply"])
        self.assertIn("diag_frameNo", SQF["apply"])
        for state in ("amm_press", "amm_jumpHeld", "amm_slideHeld", "amm_state", "amm_trace", "amm_unit"):
            self.assertIn(state, SQF["reset"])
        for name in ("step", "steer", "impulse", "damp", "impact", "landing", "slope", "slide"):
            self.assertNotRegex(SQF[name], r"\b(?:player|velocity|time|missionNamespace|setVelocity|diag_tickTime|inputAction)\b")

    def test_damage_observers(self):
        hooks = SQF["damageHooks"]
        for event in ("HandleDamage", "Hit"):
            self.assertIn(f'addEventHandler ["{event}"', hooks)
            self.assertIn(f'removeEventHandler ["{event}"', hooks)
        self.assertIn('getEventHandlerInfo ["HandleDamage"', hooks)
        self.assertRegex(hooks, r'"HandleDamage",_this\] call amm_fnc_damageEvent;\s+nil\s+}')
        self.assertIn("[objNull] call amm_fnc_damageHooks", SQF["reset"])
        self.assertNotRegex("\n".join(SQF.values()),
                            r"(?i)\b(?:setDamage|setHit\w*|allowDamage|removeAllEventHandlers|setUnitPos\w*)\b")
        for name in ("damageEvent", "damageHooks", "contactLog"):
            self.assertNotIn("amm_fnc_apply", SQF[name])

    def test_settings_and_version(self):
        settings = re.findall(r'\["(amm_\w+)","(?:CHECKBOX|LIST|SLIDER)","([^"]*)","([^"]*)",', SQF["preInit"])
        self.assertEqual(len(settings), len(re.findall(r'"(?:CHECKBOX|LIST|SLIDER)"', SQF["preInit"])))
        self.assertGreaterEqual(len(settings), 53)
        self.assertEqual(len(set(k for k, _, _ in settings)), len(settings))
        for key, label, hint in settings:
            self.assertRegex(label, "[А-Яа-я]", key)
            self.assertRegex(hint, "[А-Яа-я]", key)
        config = (ROOT / ".hemtt/project.toml").read_text(encoding="utf-8")
        self.assertEqual(".".join(re.findall(r"^(?:major|minor|patch) = (\d+)", config, re.M)), VERSION)
        self.assertIn('inputAction "MoveBack"', SQF["sample"])

    def test_components(self):
        self.assertNotIn('"amm_animations"', CONFIG)
        self.assertNotIn('"amm_audio"', CONFIG)
        self.assertIn('"AMM — Advanced Sliding"', SQF["preInit"])
        self.assertIn('"AMM — Audio"', SQF["preInit"])
        for key in ("amm_sound", "amm_broadcast", "amm_vanilla"):
            self.assertRegex(SQF["preInit"], rf'\["{key}","CHECKBOX",.*?,false\]')
        self.assertIn("amm_soundOthers && amm_broadcast", SQF["sound"])
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            manifest = stage(folder)
            self.assertEqual(manifest, dict(main=set(SQF), animations={"slidePose"}, audio=set()))
            for name in manifest:
                self.assertEqual((folder / "addons" / name / "$PBOPREFIX$").read_text().strip(),
                                 rf"x\amm\addons\{name}")
            for file in folder.rglob("*"):
                self.assertNotIn("tests", file.parts)
                self.assertNotIn(file.suffix, (".log", ".rpt", ".pbo", ".bisign", ".biprivatekey"))

    def test_horn_resource(self):
        data = (ROOT / "addons/audio/sounds/bhop_horn.ogg").read_bytes()
        self.assertEqual(sha256(data).hexdigest(), "7c357fc551ee1f68fb27c458bdcb1f57e098dc7e5e0398e2942d36e088d56b25")
        self.assertTrue(data.startswith(b"OggS"))
        start = data.index(b"\x01vorbis")
        self.assertEqual(struct.unpack_from("<IBI", data, start + 7), (0, 1, 44100))
        last = data.rindex(b"OggS")
        self.assertTrue(data[last + 5] & 4)
        self.assertEqual(struct.unpack_from("<Q", data, last + 6)[0], 25088)
        audio = (ROOT / "addons/audio/config.cpp").read_text(encoding="utf-8")
        self.assertIn(r"x\amm\addons\audio\sounds\bhop_horn.ogg", audio)
        self.assertIn('configFile >> "CfgSounds" >> "amm_bhopHorn" >> "sound"', SQF["sound"])

    def test_no_game_assets_or_keys(self):
        for path in ADDON.parent.rglob("*"):
            self.assertNotIn(path.suffix.lower(), (".pbo", ".dll", ".biprivatekey", ".bisign", ".rpt"))
        self.assertIn(".hemttprivatekey", (ROOT / ".gitignore").read_text())


class Observer(unittest.TestCase):
    def setUp(self):
        self.rows = [dict(mode=mode, run=i, a_s=t, b_s=t) for mode, t in (("sprint",10),("amm",8)) for i in (1,2,3)]

    def test_exact_threshold(self):
        base, active, gain, metrics, ok = compare(self.rows, 100)
        self.assertEqual((base, active), (10, 8))
        self.assertAlmostEqual(gain, 20)
        self.assertTrue(ok)
        self.assertEqual(len(metrics), 6)

    def test_disagreement_or_no_gain(self):
        self.rows[-1]["a_s"] = 6
        self.assertFalse(compare(self.rows, 100)[-1])
        for row in self.rows[-3:]:
            row["a_s"] = row["b_s"] = 9
        self.assertFalse(compare(self.rows, 100)[-1])

    def test_reject_incomplete_or_invalid(self):
        for rows in (self.rows[:-1], self.rows + self.rows[:1], [dict(self.rows[0], a_s="nan")] + self.rows[1:]):
            with self.assertRaises(ValueError):
                compare(rows, 100)
